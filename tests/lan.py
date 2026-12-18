"""Run one host, an active client, and eight late joiners via real ENet."""
import subprocess, pathlib, sys, time, os
root=pathlib.Path(__file__).resolve().parents[1]
out=root/'.work'
out.mkdir(exist_ok=True)
exe=sys.argv[1] if len(sys.argv)>1 else 'godot'
workers={}
full='--full' in sys.argv
sync='--sync' in sys.argv
def start(role):
    console=(out/(role+'.txt')).open('w',encoding='utf-8')
    args=[exe,'--headless','--path',str(root/'game'),'--max-fps','60','--log-file',str(out/(role+'.log')),'--script','res://tests/full.gd' if full else ('res://tests/sync.gd' if sync else 'res://tests/net.gd'),'--',role]
    profile=str(out/('lan28-'+role))
    workers[role]=subprocess.Popen(args,env=dict(os.environ,APPDATA=profile,LOCALAPPDATA=profile),stdout=console,stderr=subprocess.STDOUT)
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
    if not full:
        wait_message('ADD_EIGHT',15)
        for n in range(1 if sync else 8): start('extra'+str(n))
    for p in workers.values(): p.wait(210 if full else 40)
    for role,p in workers.items():
        data=read(role)
        assert p.returncode==0 and ('ROUND_COMPLETE' if full else 'FINISHED') in data and 'FAILED' not in data,role
        assert not any('ERROR:' in line and 'root certificate store' not in line for line in data.splitlines()),role
finally:
    for role,p in workers.items():
        if p.poll()==None: p.terminate()
        print(read(role)[-1600:])
