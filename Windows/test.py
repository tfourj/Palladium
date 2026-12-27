import pathlib, subprocess as sp,sys,tempfile,http.server,threading,functools
ff='runtime/tools/ffmpeg.exe'
with tempfile.TemporaryDirectory() as d:
    p=pathlib.Path(d)
    sp.run([ff,'-v','error','-f','lavfi','-i','color=blue:s=320x240:d=1','-f','lavfi','-i','sine=frequency=440:duration=1',str(p/'sample.mp4')],check=True)
    s=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(http.server.SimpleHTTPRequestHandler,directory=d))
    threading.Thread(target=s.serve_forever,daemon=True).start()
    for m in ['Video','Audio','Stumm','Galerie']:
        out=p/m
        r=sp.run([sys.executable,'-I','-X','utf8','worker.py',m,'1080','mp3','0','0','0',str(out),'',f'http://127.0.0.1:{s.server_port}/sample.mp4'],capture_output=True,encoding='utf8')
        print(m,r.returncode,r.stderr[-420:],list(out.rglob('*.*')))
        assert r.returncode==0
        f=next(out.rglob('*.*'))
        info=sp.run([ff,'-i',str(f)],capture_output=True,encoding='utf8').stderr
        assert ('Audio:' in info)==(m!='Stumm') and ('Video:' in info)==(m!='Audio')
    import shutil
    shutil.copy('../Palladium/Resources/Assets.xcassets/palladium_dark.imageset/palladium_dark.png',p/'sample.png')
    app=pathlib.Path('App/Palladium.exe').resolve()
    r=sp.run([str(app),'--preview',str(s.server_port)],cwd=d,timeout=40)
    print(r.returncode,flush=True)
    print((p/'result.txt').read_text(encoding='utf8')[:900])
    assert r.returncode==0
    for ext in ['png','mp4']:
        assert next((p/'ui-test').rglob('*.'+ext)).read_bytes()==(p/('sample.'+ext)).read_bytes()
    print('UI queue and both files OK')
    s.shutdown()
