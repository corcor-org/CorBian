#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
import sys, json
from pathlib import Path
fails=[]
def check(cond,msg):
    if cond: print('PASS',msg)
    else: print('FAIL',msg); fails.append(msg)
class Sim:
    def __init__(self, code):
        self.code=bytearray(0x1000); self.code[:len(code)]=code
        self.x=bytearray(0x1800); self.sfr={0xfc:0xa5,0xfd:0xa5}
        self.A=0; self.DPTR=0; self.R6=0; self.R7=0; self.pc=0; self.movx_seen=False; self.bad_sfr=False
    def step(self, on_movx=None):
        op=self.code[self.pc]; pc=(self.pc+1)&0xffff; self.pc=pc
        def imm8():
            v=self.code[self.pc]; self.pc=(self.pc+1)&0xffff; return v
        def imm16():
            hi=self.code[self.pc]; lo=self.code[self.pc+1]; self.pc=(self.pc+2)&0xffff; return (hi<<8)|lo
        def rel():
            d=imm8(); return d-256 if d&0x80 else d
        if op==0x02: self.pc=imm16()
        elif op==0xE4: self.A=0
        elif op==0xF5:
            d=imm8()
            if d not in (0xfc,0xfd): raise RuntimeError(f'unsupported SFR {d:#x}')
            self.sfr[d]=self.A
        elif op==0x90: self.DPTR=imm16()
        elif op==0xF0:
            if not self.movx_seen and (self.sfr[0xfc]!=0 or self.sfr[0xfd]!=0): self.bad_sfr=True
            self.movx_seen=True
            if self.DPTR>=len(self.x): raise RuntimeError(f'XDATA write out of range {self.DPTR:#x}')
            self.x[self.DPTR]=self.A
            if on_movx: on_movx(self,self.DPTR)
        elif op==0xA3: self.DPTR=(self.DPTR+1)&0xffff
        elif op==0xE0:
            if not self.movx_seen and (self.sfr[0xfc]!=0 or self.sfr[0xfd]!=0): self.bad_sfr=True
            self.movx_seen=True
            if self.DPTR>=len(self.x): raise RuntimeError(f'XDATA read out of range {self.DPTR:#x}')
            self.A=self.x[self.DPTR]
        elif op==0x74: self.A=imm8()
        elif op==0x04: self.A=(self.A+1)&0xff
        elif op==0x70:
            d=rel()
            if self.A: self.pc=(self.pc+d)&0xffff
        elif op==0x7F: self.R7=imm8()
        elif op==0x7E: self.R6=imm8()
        elif op==0xDE:
            d=rel(); self.R6=(self.R6-1)&0xff
            if self.R6: self.pc=(self.pc+d)&0xffff
        elif op==0xDF:
            d=rel(); self.R7=(self.R7-1)&0xff
            if self.R7: self.pc=(self.pc+d)&0xffff
        else: raise RuntimeError(f'unsupported opcode {op:#04x} at {self.pc-1:#x}')
    def le32(self,off): return int.from_bytes(self.x[off:off+4],'little')
    def setle32(self,off,v): self.x[off:off+4]=(v&0xffffffff).to_bytes(4,'little')
def main():
    code=Path(sys.argv[1]).read_bytes()
    # full multi-loop run from reset
    sim=Sim(code); key=0x12345678; sim.setle32(0x1608,key)
    stable=0; seq_errors=[]; active=[False]
    def on_write(sm,addr):
        nonlocal stable
        if active[0] and 0x1614<=addr<=0x1617:
            v=sm.le32(0x1614)
            if v&1==0:
                if v!=((stable+2)&0xffffffff): seq_errors.append(v)
                stable=v
    # locate loop label from manifest symbols if available
    mpath=Path(sys.argv[1]).with_suffix('.manifest.json')
    loop=0x73
    if mpath.exists():
        md=json.loads(mpath.read_text()); loop=md.get('symbols',{}).get('loop',0x73)
    loops=0; steps=0
    while steps<15000000:
        if sim.pc==loop and sim.movx_seen:
            active[0]=True
            loops+=1
            if sim.le32(0x1610)>=310: break
        sim.step(on_write); steps+=1
    else: raise SystemExit('simulation timeout')
    check(not sim.bad_sfr,'firmware_sfr_fc_fd_zero_before_movx')
    check(not seq_errors,f'firmware_300loops_no_even_intermediate_seq errors={seq_errors[:3]}')
    check(sim.le32(0x1600)==0x31354243,'firmware_magic_CB51')
    check(sim.le32(0x1604)==2,'firmware_version_2')
    check(sim.le32(0x1608)==key and sim.le32(0x160c)==key,'firmware_bootkey_echo')
    check(sim.x[0x1618]==1 and sim.x[0x1619]==0,'firmware_state_running')
    ctr=sim.le32(0x1610); seq=sim.le32(0x1614)
    check(ctr>=310,f'firmware_counter_ge_310 ({ctr})')
    check(seq==(2*ctr)&0xffffffff and seq%2==0,f'firmware_seq_even_matches ({seq})')
    # carry tests for s2 increment (odd -> even) from ff/ffff/ffffff/ffffffff
    pat=bytes([0x90,0x16,0x14,0xe0,0x04])
    poss=[]; i=0
    while True:
        j=code.find(pat,i)
        if j<0: break
        poss.append(j); i=j+1
    check(len(poss)>=2,f'firmware_found_two_seq_increment_sites ({poss})')
    if len(poss)>=2:
        start=poss[-1]
        for preset in (0xff,0xffff,0xffffff,0xffffffff):
            sm=Sim(code)
            for k in range(4): sm.x[0x1614+k]=(preset>>(8*k))&0xff
            # speed: patch delay not needed; stop at first even seq after write
            sm.pc=start; seen=[]; final=None; bad=[]
            def ow(s2,addr):
                nonlocal final
                if 0x1614<=addr<=0x1617:
                    v=s2.le32(0x1614); seen.append(v)
                    if v&1==0:
                        final=v
            for _ in range(200):
                sm.step(ow)
                if final is not None: break
            expected=(preset+1)&0xffffffff
            intermediates=seen[:-1] if seen else []
            ok=final==expected and all(v&1 for v in intermediates) and all(not (v&1==0) for v in intermediates)
            check(ok,f'firmware_seq_carry_{preset:x}_intermediate_odd_final_{expected:x} seen={[hex(v) for v in seen]}')
    if fails:
        print(f'fw_sim FAIL count={len(fails)}'); sys.exit(1)
    print('fw_sim PASS')
if __name__=='__main__': main()
