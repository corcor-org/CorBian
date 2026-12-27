// SPDX-License-Identifier: LicenseRef-CPUL-1.0
/*
 * Copyright (c) 2026 CorBian contributors. All rights reserved.
 * Original CorBian implementation under CPUL-1.0: free Personal Edition
 * only for natural persons for private non-commercial use; organizations
 * (incl. associations) and commercial use require a Professional Edition
 * license; redistribution requires written permission. See LICENSE and
 * LICENSES/CPUL-1.0.txt.
 */
/* SG2000 C906L system messages. No CPU reset, firmware load or SEC_SYS access. */
#include <linux/completion.h>
#include <linux/fs.h>
#include <linux/interrupt.h>
#include <linux/miscdevice.h>
#include <linux/module.h>
#include <linux/of_address.h>
#include <linux/platform_device.h>
#include <linux/uaccess.h>
#include "rtos_cmdqu.h"
#include "cvi_spinlock.h"

#define EN(cpu) (4 * (cpu))
#define CLEAR(cpu) (0x10 + 16 * (cpu))
#define IRQ_STATUS(cpu) (CLEAR(cpu) + 8)
#define SET 0x60
#define SLOT(i) (0x400 + 8 * (i))
#define LINUX_CPU 1
#define RTOS_CPU 2
#define SNAPSHOT_LEN 40

/* The wire format has no transaction ID. Serialize, and latch faults until
 * re-initialisation. One outstanding async callback per exclusive open. */
static DEFINE_MUTEX(access_lock);
static DEFINE_SPINLOCK(rx_lock);
static DECLARE_COMPLETION(arrived);
static struct cvi_lock hw;
static void __iomem *regs, *reserved;
static struct resource region;
static cmdqu_t reply;
static int expected = -1;
static bool opened, fault, subscribed, pending;
static u32 config_addr;

static irqreturn_t receive(int irq, void *data)
{
	u8 set = readb(regs + IRQ_STATUS(LINUX_CPU));
	int i;

	if (!set)
		return IRQ_NONE;
	for (i = 0; i < 8; ++i) {
		u32 header, param;
		void __iomem *slot = regs + SLOT(i);

		if (!(set & BIT(i)))
			continue;
		writeb(BIT(i), regs + CLEAR(LINUX_CPU));
		writeb(readb(regs + EN(LINUX_CPU)) & ~BIT(i), regs + EN(LINUX_CPU));
		header = readl(slot);
		if ((header >> 24) != 1)
			continue; /* Never free a Linux-owned or unknown slot. */
		param = readl(slot + 4);
		writel(0, slot + 4);
		writel(0, slot);
		spin_lock(&rx_lock);
		if ((header & 255) == IP_SYSTEM && expected == ((header >> 8) & 127)) {
			reply.ip_id = IP_SYSTEM;
			reply.cmd_id = expected;
			reply.block = (header >> 15) & 1;
			reply.resv.mstime = header >> 16;
			reply.param_ptr = param;
			expected = -1;
			complete(&arrived);
		}
		spin_unlock(&rx_lock);
	}
	return IRQ_HANDLED;
}

static int transmit(cmdqu_t c, bool async)
{
	int i, rc = cvi_lock_acquire(&hw);

	if (rc)
		return rc;
	for (i = 0; i < 8; ++i)
		if (!readl(regs + SLOT(i)))
			break;
	if (i == 8)
		return cvi_lock_release(&hw) ?: -ENOBUFS;
	spin_lock_irq(&rx_lock);
	reinit_completion(&arrived);
	expected = c.cmd_id == SYS_CMD_INFO_LINUX_INIT_DONE ?
		   SYS_CMD_INFO_RTOS_INIT_DONE : c.cmd_id;
	spin_unlock_irq(&rx_lock);
	writel(0, regs + SLOT(i) + 4);
	writel(IP_SYSTEM | (c.cmd_id << 8) | (!async << 15) | BIT(16), regs + SLOT(i));
	writeb(BIT(i), regs + CLEAR(RTOS_CPU));
	writeb(readb(regs + EN(RTOS_CPU)) | BIT(i), regs + EN(RTOS_CPU));
	writeb(BIT(i), regs + SET);
	rc = cvi_lock_release(&hw);
	if (rc)
		fault = true;
	return rc;
}

static int collect(void __user *dst, unsigned int ms)
{
	long ret = wait_for_completion_interruptible_timeout(&arrived, msecs_to_jiffies(ms));

	pending = false;
	if (ret <= 0) {
		fault = true;
		return ret ?: -ETIMEDOUT;
	}
	if (reply.cmd_id == SYS_CMD_INFO_RTOS_INIT_DONE) {
		u32 addr = reply.param_ptr;

		if (!IS_ALIGNED(addr, 4) || addr < region.start ||
		    addr > region.end + 1 - SNAPSHOT_LEN)
			return -ERANGE;
		config_addr = addr;
	}
	return copy_to_user(dst, &reply, sizeof(reply)) ? -EFAULT : 0;
}

static long control(struct file *fp, unsigned int op, unsigned long arg)
{
	void __user *ptr = (void __user *)arg;
	cmdqu_t c;
	int rc;
	u8 bytes[SNAPSHOT_LEN];

	guard(mutex)(&access_lock);
	if (!regs || fault)
		return -EIO;
	if (op == RTOS_CMDQU_SNAPSHOT) {
		if (!config_addr || pending)
			return -ENODATA;
		memcpy_fromio(bytes, reserved + (config_addr - region.start), sizeof(bytes));
		return copy_to_user(ptr, bytes, sizeof(bytes)) ? -EFAULT : 0;
	}
	if (op != RTOS_CMDQU_REQUEST && op != RTOS_CMDQU_REQUEST_FREE &&
	    op != RTOS_CMDQU_SEND && op != RTOS_CMDQU_SEND_WAIT)
		return -ENOTTY;
	if (pending)
		return -EBUSY;
	if (copy_from_user(&c, ptr, sizeof(c)))
		return -EFAULT;
	if (c.ip_id != IP_SYSTEM || c.param_ptr)
		return -EINVAL;
	if (op == RTOS_CMDQU_REQUEST || op == RTOS_CMDQU_REQUEST_FREE) {
		subscribed = op == RTOS_CMDQU_REQUEST;
		return 0;
	}
	if (c.cmd_id != SYS_CMD_INFO_TRANS && c.cmd_id != SYS_CMD_INFO_LINUX_INIT_DONE &&
	    c.cmd_id != SYS_CMD_INFO_LINUX && c.cmd_id != SYS_CMD_INFO_RTOS)
		return -EOPNOTSUPP;
	if (op == RTOS_CMDQU_SEND && !subscribed)
		return -ENOTCONN;
	if (op == RTOS_CMDQU_SEND_WAIT && (!c.resv.mstime || c.resv.mstime > 5000))
		return -EINVAL;
	rc = transmit(c, op == RTOS_CMDQU_SEND);
	if (rc)
		return rc;
	if (op == RTOS_CMDQU_SEND_WAIT)
		return collect(ptr, c.resv.mstime);
	pending = true;
	return 0;
}

static ssize_t callback(struct file *fp, char __user *buf, size_t count, loff_t *offset)
{
	int rc;

	guard(mutex)(&access_lock);
	if (!regs || fault || !pending)
		return -ENODATA;
	if (count < sizeof(cmdqu_t))
		return -EINVAL;
	rc = collect(buf, 1000);
	return rc ? rc : sizeof(cmdqu_t);
}

static int claim(struct inode *inode, struct file *fp)
{
	guard(mutex)(&access_lock);
	if (!regs || opened)
		return -EBUSY;
	opened = true;
	return nonseekable_open(inode, fp);
}

static int release_client(struct inode *inode, struct file *fp)
{
	guard(mutex)(&access_lock);
	fault |= pending;
	opened = pending = subscribed = false;
	config_addr = 0;
	return 0;
}

static const struct file_operations ops = {
	.owner = THIS_MODULE, .open = claim, .release = release_client,
	.unlocked_ioctl = control, .read = callback,
};

static struct miscdevice cmddev = {
	.minor = MISC_DYNAMIC_MINOR, .name = RTOS_CMDQU_DEV_NAME,
	.fops = &ops, .mode = 0600,
};

static int bind_cmdqu(struct platform_device *pdev)
{
	struct resource *res = platform_get_resource(pdev, IORESOURCE_MEM, 0);
	struct device *dev = &pdev->dev;
	struct device_node *mem;
	void __iomem *base;
	int irq, rc;

	BUILD_BUG_ON(sizeof(cmdqu_t) != 8);
	guard(mutex)(&access_lock);
	if (regs || opened)
		return -EBUSY;
	if (!res || res->start != 0x1900000 || resource_size(res) != 0x1000)
		return -EINVAL;
	mem = of_parse_phandle(dev->of_node, "memory-region", 0);
	if (!mem)
		return -ENODEV;
	rc = of_address_to_resource(mem, 0, &region);
	if (!of_property_read_bool(mem, "no-map"))
		rc = -EINVAL;
	of_node_put(mem);
	if (rc || region.start != 0x9fe00000 || resource_size(&region) != SZ_2M)
		return -EINVAL;
	irq = platform_get_irq_byname(pdev, "mailbox");
	if (irq < 0)
		return irq;
	base = devm_ioremap_resource(dev, res);
	if (IS_ERR(base))
		return PTR_ERR(base);
	reserved = devm_ioremap(dev, region.start, resource_size(&region));
	if (!reserved)
		return -ENOMEM;
	/* FSBL handoff still present? Retry later instead of failing permanently:
	 * the RTOS clears 0x1900400 only after it has consumed the config. */
	if (readl(base + SLOT(0)) == 0xa55ac906)
		return -EPROBE_DEFER;
	hw.field = base + 0xc0 + 4 * 4;
	regs = base;
	expected = -1;
	fault = false;
	rc = request_irq(irq, receive, 0, RTOS_CMDQU_DEV_NAME, pdev);
	if (!rc) {
		rc = misc_register(&cmddev);
		if (rc)
			free_irq(irq, pdev);
	}
	if (rc)
		regs = NULL;
	else
		platform_set_drvdata(pdev, (void *)(long)irq);
	return rc;
}

static void unbind_cmdqu(struct platform_device *pdev)
{
	misc_deregister(&cmddev);
	guard(mutex)(&access_lock);
	free_irq((long)platform_get_drvdata(pdev), pdev);
	regs = NULL;
}

static const struct of_device_id ids[] = {
	{ .compatible = "cvitek,rtos_cmdqu" }, {}
};
MODULE_DEVICE_TABLE(of, ids);
static struct platform_driver cmd_driver = {
	.probe = bind_cmdqu, .remove = unbind_cmdqu,
	.driver = { .name = RTOS_CMDQU_DEV_NAME, .of_match_table = ids },
};
module_platform_driver(cmd_driver);
MODULE_DESCRIPTION("SG2000 C906L system command queue");
MODULE_LICENSE("Proprietary");
