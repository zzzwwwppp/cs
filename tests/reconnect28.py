"""Loopback-only deterministic transport impairment for two local game instances."""
import sys, subprocess, socket, select, time, pathlib, heapq, os
root=pathlib.Path(__file__).resolve().parents[1]
work=root/'.work'
workers={}
def start(role):
    profile=work/('link28-'+role)
    profile.mkdir(exist_ok=True,parents=True)
    log=work/('link28-'+role+'.log')
    args=[sys.argv[1],'--headless','--path',str(root/'game'),'--max-fps','60','--log-file',str(log),'--script','res://tests/reconnect28.gd','--',role]
    with log.with_suffix('.txt').open('wb') as f:
        workers[role]=subprocess.Popen(args,env=dict(os.environ,APPDATA=str(profile),LOCALAPPDATA=str(profile)),stdout=f,stderr=f)
def read(role):
    return (work/('link28-'+role+'.txt')).read_text('utf8',errors='replace')
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
s.bind(('127.0.0.1',27829))
server=('127.0.0.1',27816)
queue=[]
peer=None
n=lost=0
blackout=0
cut=0
try:
    start('host')
    end=time.monotonic()+36
    while time.monotonic()<end:
        if 'client' not in workers and 'HOST_READY' in read('host'):start('client')
        if all(p.poll()!=None for p in workers.values()):break
        if not blackout and 'STEP 2 team' in read('host'):blackout=time.monotonic()+2.6
        if select.select([s],[],[],.003)[0]:
            try:data,addr=s.recvfrom(65536)
            except ConnectionResetError:continue
            if addr!=server:peer=addr
            dest=peer if addr==server else server
            n+=1
            if time.monotonic()<blackout:cut+=1
            elif n%25==0:lost+=1
            elif dest:heapq.heappush(queue,(time.monotonic()+.055,n,data,dest))
        while queue and queue[0][0]<=time.monotonic():
            _,_,packet,dest=heapq.heappop(queue)
            s.sendto(packet,dest)
    assert lost and len(workers)==2
    for role,p in workers.items():
        assert p.poll()==0 and 'FINISHED' in read(role) and not any('ERROR:' in line and 'certificate store' not in line for line in read(role).splitlines()),role
finally:
    for role,p in workers.items():
        if p.poll() is None:p.terminate()
        print(read(role)[-1300:])
    print('ONE WAY 55ms, total',n,'dropped',lost,'blackout',cut)
    s.close()
