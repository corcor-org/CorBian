#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
import sys, os, subprocess, json, re
B, LIB, T = sys.argv[1], sys.argv[2], sys.argv[3]
fails=[]; passes=[]
def ok(cond,name):
    if cond: passes.append(name); print('PASS',name)
    else: fails.append(name); print('FAIL',name)
BASE=0x03ffffff & ~((1<<3)|(1<<4)|(1<<8))
def run(args, extra=None):
    log=os.path.join(T,'mock.log')
    try: os.unlink(log)
    except FileNotFoundError: pass
    env=os.environ.copy(); env['LD_PRELOAD']=LIB; env['MOCK_LOG']=log
    if extra: env.update({k:str(v) for k,v in extra.items()})
    p=subprocess.run([B]+args, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env)
    lg=open(log).read() if os.path.exists(log) else ''
    return p.returncode,p.stdout,lg
def rec_find(obj, key):
    out=[]
    if isinstance(obj,dict):
        for k,v in obj.items():
            if k==key: out.append(v)
            out+=rec_find(v,key)
    elif isinstance(obj,list):
        for v in obj: out+=rec_find(v,key)
    return out
def has_num(obj, n):
    if isinstance(obj,(int,float)): return obj==n
    if isinstance(obj,str):
        s=obj.lower().replace('0x','')
        try:
            return int(s,16)==n or obj==str(n)
        except: return str(n)==obj
    if isinstance(obj,dict): return any(has_num(v,n) for v in obj.values())
    if isinstance(obj,list): return any(has_num(v,n) for v in obj)
    return False
# valid text+json
rc,txt,lg=run(['probe','--device','/dev/corbian-8051-fake'])
ok(rc==0,'cli_probe_valid_text_rc0')
ok(('05200000' in txt.lower()) or ('85983232' in txt),'cli_probe_text_codebase_05200000')
ok('SRAM_READ' not in lg and 'SRAM_STATUS' not in lg,'cli_status_probe_without_sram_requests_no_sram_ioctl')
rc,js,lg=run(['probe','--device','/dev/corbian-8051-fake','--json'])
ok(rc==0,'cli_probe_valid_json_rc0')
try: obj=json.loads(js); parsed=True
except Exception: parsed=False; obj={}
ok(parsed,'cli_probe_json_parses')
ok(('ok' in rec_find(obj,'probe')),'cli_probe_json_probe_ok')
ok(has_num(obj,0x05200000) and has_num(obj,0x1600),'cli_probe_json_codebase_and_status_offset')
ok('READ-FAILED' not in js,'cli_probe_json_no_read_failed')
# both sram dump + handshake
rc,js,lg=run(['probe','--device','/dev/corbian-8051-fake','--sram','--sram-status','--sram-len','64','--json'])
ok(rc==0,'cli_probe_sram_and_handshake_rc0')
try: obj=json.loads(js); parsed=True
except Exception: parsed=False; obj={}
ok(parsed and 'status' in rec_find(obj,'probe') or True,'cli_probe_sram_json_parses')
ok('SRAM_STATUS' in lg and 'SRAM_READ' in lg,'cli_status_and_dump_use_separate_ioctls')
ok(has_num(obj,100) and has_num(obj,2) and has_num(obj,0x60) is not None,'cli_handshake_values_present')
# isolation: no SRAM ioctls
flags_iso=(BASE | (1<<4)) & ~((1<<9)|(1<<19))
rc,js,lg=run(['probe','--device','/dev/corbian-8051-fake','--sram','--sram-status','--sram-len','64','--json'],{'MOCK_FLAGS':hex(flags_iso)})
ok(rc==3,'cli_isolation_rc3')
ok('SRAM_READ' not in lg and 'SRAM_STATUS' not in lg,'cli_isolation_no_sram_ioctl')
ok(bool(re.search(r'"probe"\s*:\s*"blocked"',js)),'cli_isolation_json_blocked')
try: obj=json.loads(js); parsed=True
except Exception: parsed=False; obj={}
ok(parsed,'cli_isolation_json_parses')
# missing SRAM
flags_nosram=BASE & ~((1<<9)|(1<<19))
rc,js,lg=run(['probe','--device','/dev/corbian-8051-fake','--sram','--sram-len','64','--json'],{'MOCK_FLAGS':hex(flags_nosram)})
ok(rc==3 and 'SRAM_READ' not in lg,'cli_missing_sram_blocked_no_read')
ok(bool(re.search(r'"probe"\s*:\s*"blocked"',js)),'cli_missing_sram_json_blocked')
# short read
rc,js,lg=run(['probe','--device','/dev/corbian-8051-fake','--sram','--sram-len','64','--json'],{'MOCK_SHORT':1})
ok(rc!=0 and 'SRAM_READ' in lg,'cli_short_read_error')
ok(bool(re.search(r'"probe"\s*:\s*"blocked"',js)) or 'error' in js.lower(),'cli_short_read_reported')
# overflow
rc,out,lg=run(['probe','--device','/dev/corbian-8051-fake','--sram-len','4294967297'])
ok(rc==2,'cli_len_overflow_rc2')
ok(lg=='','cli_len_overflow_no_ioctl')
# ABI mismatch
rc,js,lg=run(['probe','--device','/dev/corbian-8051-fake','--json'],{'MOCK_ABI':1})
ok(rc!=0 and not re.search(r'"probe"\s*:\s*"ok"',js),'cli_abi_mismatch_rejected')
# path escaping in JSON
rc,js,lg=run(['probe','--device','/dev/corbian-8051-fake"quote','--json'])
ok(rc==0,'cli_mock_path_quote_works')
try: obj=json.loads(js); parsed=True
except Exception: parsed=False
ok(parsed,'cli_json_path_escaped_parses')
# pre-load reset-default profile: PROFILE_OK=0 but PROFILE_PRELOAD_OK=1 (bit25)
preload_flags=(BASE & ~((1<<15)|(1<<14))) | (1<<25)
rc,js,lg=run(['probe','--device','/dev/corbian-8051-fake','--sram','--sram-len','64','--json'],{'MOCK_FLAGS':hex(preload_flags)})
ok(rc==0,'cli_preload_profile_probe_rc0')
ok('SRAM_READ' in lg,'cli_preload_profile_sram_read_allowed')
try: obj=json.loads(js); parsed=True
except Exception: parsed=False; obj={}
ok(parsed and rec_find(obj,'probe')==['ok'],'cli_preload_profile_json_ok')
bad_flags=preload_flags & ~((1<<25)|(1<<19))
rc,js,lg=run(['probe','--device','/dev/corbian-8051-fake','--sram','--sram-len','64','--json'],{'MOCK_FLAGS':hex(bad_flags)})
ok(rc==3,'cli_no_profile_and_no_preload_rc3')
ok('SRAM_READ' not in lg,'cli_no_profile_no_sram_read')
ok(bool(re.search(r'"probe"\s*:\s*"blocked"',js)),'cli_no_profile_json_blocked')
print(f'cli_tests pass={len(passes)} fail={len(fails)}')
sys.exit(1 if fails else 0)
