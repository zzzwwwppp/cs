"""Run two local ENet instances. --voice uses synthetic silence only."""
import subprocess, pathlib, sys, time
root=pathlib.Path(__file__).resolve().parents[1]
out=root/'.work'
out.mkdir(exist_ok=True)
exe=sys.argv[1] if len(sys.argv)>1 else 'godot'
workers={}
voice='--voice' in sys.argv
def start(role):
    console=(out/(role+'.txt')).open('w',encoding='utf-8')
    args=[exe,'--headless','--path',str(root/'game'),'--max-fps','60','--log-file',str(out/(role+'.log')),'--script','res://tests/voice23.gd' if voice else 'res://tests/room23.gd','--',role]
    workers[role]=subprocess.Popen(args,stdout=console,stderr=subprocess.STDOUT)
    console.close()
def read(role):
    return (out/(role+'.txt')).read_text(encoding='utf-8',errors='replace')
def wait_message(msg,timeout):
    end=time.time()+timeout
    while time.time()<end:
        if msg in read('host'): return
        if any(p.poll()!=None for p in workers.values()): break
        time.sleep(.1)
    raise RuntimeError(msg+' not observed')
try:
    start('host')
    wait_message('HOST_READY',7)
    start('client')
    for p in workers.values(): p.wait(40)
    for role,p in workers.items():
        data=read(role)
        assert p.returncode==0 and 'FINISHED' in data and 'FAILED' not in data,role
        assert not any('ERROR:' in line and 'root certificate store' not in line for line in data.splitlines()),role
finally:
    for role,p in workers.items():
        if p.poll()==None: p.terminate()
        print(read(role)[-1600:])
