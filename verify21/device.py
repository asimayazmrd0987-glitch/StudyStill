"""Run only on disposable test emulators with a fresh Android user profile."""
import subprocess as sp, sys, re, time, traceback, xml.etree.ElementTree as ET
from pathlib import Path
out=Path('evidence')
out.mkdir(exist_ok=True)
pkg='study.still.focus.home.preview'
app=pkg+'/study.still.focus.MainActivity'
def adb(*args):
    return sp.check_output(['adb',*map(str,args)],timeout=45).decode('utf8','replace').strip()
def sh(*args): return adb('shell',*args)
def snap(name):
    (out/(name+'.png')).write_bytes(sp.check_output(['adb','exec-out','screencap','-p'],timeout=18))
def tree(name):
    for i in range(3):
        if 'dumped' in sh('uiautomator','dump','/sdcard/check.xml').lower():
            xml=sh('cat','/sdcard/check.xml')
            (out/(name+'.xml')).write_text(xml)
            return list(ET.fromstring(xml).iter('node'))
        time.sleep(.5)
    return []
def area(n):return list(map(int,re.findall(r'\d+',n.get('bounds',''))))
def tap(x,y):sh('input','tap',int(x),int(y));time.sleep(.32)
def click(n):
    x,y,r,b=area(n)
    tap((x+r)//2,(y+b)//2)
def hit(nodes,text,x,y):
    for n in nodes:
        s=(n.get('text') or n.get('content-desc') or '').lower().strip()
        if (s==text.lower() or s.startswith(text.lower()+' ·') or (s.startswith(text.lower()) and n.get('class','').endswith('Button'))) and len(area(n))==4:
            click(n);return
    print('Using fallback coordinates for',text)
    tap(x,y)
def probe(id):return 'test.touch.'+id+'/test.touch.Probe'
def launch(component):
    result=sh('am','start','-W','-n',component)
    assert 'Error:' not in result,result
    time.sleep(.65)
def cover():
    return 'App Block timer' in sh('dumpsys','window','windows')
def top(id):
    windows=sh('dumpsys','activity','activities')
    assert any('resumedactivity' in line.lower() and 'test.touch.'+id in line for line in windows.splitlines()),'probe in background: '+id
def waitCover(wanted,limit=5):
    start=time.monotonic()
    while time.monotonic()-start<limit:
        if cover()==wanted:return
        time.sleep(.15)
    raise AssertionError('Expected overlay='+str(wanted))
def count(id):return sh('logcat','-d','-s','ProbeTap:I').count('test.touch.'+id+' tap ')
def touch(id,blocked,name):
    top(id)
    waitCover(blocked)
    before=count(id)
    snap(name)
    for _ in range(2):tap(120,280)
    after=count(id)
    assert after-before==(0 if blocked else 2),(id,blocked,before,after)
    assert cover()==blocked,'Overlay changed during input'
    print('PASS',name,'resumed='+id,'overlay='+str(blocked),'taps received='+str(after-before)+'/2')
def test():
    assert adb('get-serialno').startswith('emulator-')
    print('Android',sh('getprop','ro.build.version.release'),'API',sh('getprop','ro.build.version.sdk'))
    print(adb('install','/tmp/public.apk'))
    sh('wm','size','720x1440');sh('wm','density','320')
    sh('input','keyevent','KEYCODE_WAKEUP');sh('wm','dismiss-keyguard')
    for op in ['GET_USAGE_STATS','SYSTEM_ALERT_WINDOW']:
        sh('appops','set',pkg,op,'allow')
        print(sh('appops','get',pkg,op))
    if int(sh('getprop','ro.build.version.sdk'))>=33:
        sh('pm','grant',pkg,'android.permission.POST_NOTIFICATIONS')
    for id in ['alpha','beta','control']:
        launch(probe(id));touch(id,False,'before-'+id)
    launch(app);time.sleep(3)
    snap('home');hit(tree('home'),'App Blocker',360,1240)
    time.sleep(1)
    nodes=tree('pick')
    snap('pick')
    print('Picker',[(n.get('text','') or n.get('content-desc',''))[:35] for n in nodes if n.get('text') or n.get('content-desc')][:16])
    hit(nodes,'AAA alpha',320,570)
    hit(nodes,'AAA beta',320,700)
    snap('selected')
    hit(tree('selected'),'Done',360,1240)
    time.sleep(.5)
    timing=tree('duration')
    snap('duration')
    inputs=[n for n in timing if n.get('class','').endswith('EditText')]
    if len(inputs)>=3:click(inputs[-1])
    else:tap(584,450)
    time.sleep(.6)
    sh('input','keyevent','KEYCODE_MOVE_END','KEYCODE_DEL','KEYCODE_DEL')
    sh('input','text','45')
    time.sleep(.45)
    if re.search(r'(mInputShown|isInputViewShown|mIsInputViewShown)=true',sh('dumpsys','input_method')):
        sh('input','keyevent','KEYCODE_BACK');time.sleep(.6)
    snap('entered')
    ready=tree('entered')
    print('Duration',[(n.get('text','') or n.get('content-desc',''))[:40] for n in ready if n.get('text') or n.get('content-desc')][:25])
    start=time.monotonic()
    hit(ready,'Done',360,1240)
    time.sleep(.8)
    snap('running')
    assert 'BlockService' in sh('dumpsys','activity','services',pkg),'Foreground service did not start'
    launch(probe('alpha'));touch('alpha',True,'blocked-alpha')
    sh('input','keyevent','KEYCODE_HOME');waitCover(False)
    launch(probe('control'));touch('control',False,'allowed-control')
    launch(probe('beta'));touch('beta',True,'blocked-beta')
    launch(app);waitCover(False);snap('reopened')
    launch(probe('alpha'));touch('alpha',True,'blocked-again')
    assert time.monotonic()-start<41,'Not enough time left to monitor expiration'
    checks=0
    while time.monotonic()-start<42:
        assert cover(),'Block ended early'
        checks+=1
        time.sleep(.4)
    touch('alpha',True,'near-expiry')
    waitCover(False,8)
    elapsed=time.monotonic()-start
    print('Overlay removed after %.2fs, %d intermediate checks'%(elapsed,checks))
    assert 44.5<=elapsed<=49
    touch('alpha',False,'unlocked-alpha')
    launch(probe('beta'));touch('beta',False,'unlocked-beta')
    assert 'BlockService' not in sh('dumpsys','activity','services',pkg),'Service still present'
    launch(app);snap('finished')
    print('PASS 45s session, both selections, control, reopen, automatic expiry and service cleanup')
try:test()
except Exception:
    traceback.print_exc()
    snap('error')
    (out/'windows.txt').write_text(sh('dumpsys','window','windows'))
    log=sh('logcat','-d','-t','350')
    (out/'log.txt').write_text(log)
    print('\n'.join(l for l in log.splitlines() if 'AndroidRuntime' in l or 'chromium' in l)[-1800:])
    for name in ['error','entered','selected','pick','duration']:
        f=out/(name+'.xml')
        if f.exists():print(name,[(n.get('text') or n.get('content-desc'),n.get('bounds')) for n in ET.fromstring(f.read_text()).iter('node') if n.get('text') or n.get('content-desc')][:18])
    sys.exit(1)
