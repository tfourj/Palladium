import sys, os, subprocess, pathlib, runpy
root = pathlib.Path(__file__).resolve().parent / 'runtime'

tools = root/'tools'
os.environ['PATH'] = str(tools)+os.pathsep+os.environ['PATH']
ff = str(tools/'ffmpeg.exe')
def main(mode, height, fmt, subs, cover, playlist, folder, cookies, url):
    dest = pathlib.Path(folder)
    dest.mkdir(parents=True,exist_ok=True)
    if mode=='Galerie':
        sys.argv=['gallery-dl','--config-ignore','-d',folder]
        if cookies: sys.argv+=['--cookies',cookies]
        sys.argv+=['--',url]
        runpy.run_module('gallery_dl',run_name='__main__')
        return
    import yt_dlp
    cap='' if height=='Beste' else '[height<=?'+height+']'
    sel='bv'+cap+'+ba/b'+cap
    if mode=='Audio': sel='ba/b'
    if mode=='Stumm': sel='bv'+cap+'/b'+cap
    opts=dict(format=sel,paths={'home':folder},outtmpl={'default':'%(title).120B [%(id)s] - '+mode+'.%(ext)s'},
              windowsfilenames=True,noplaylist=playlist!='1',ffmpeg_location=str(tools),
              writesubtitles=subs=='1',subtitleslangs=['de','en'],writethumbnail=cover=='1',
              cookiefile=cookies or None,overwrites=False,noprogress=False,progress_with_newline=True,
              progress_hooks=[lambda d: print('@',round(100*d.get('downloaded_bytes',0)/(d.get('total_bytes') or d.get('total_bytes_estimate') or 1)),flush=True) if d['status']=='downloading' else None])
    node=pathlib.Path('C:/Program Files/nodejs/node.exe')
    if node.exists(): opts['js_runtimes']={'node':{'path':str(node)}}
    if mode=='Audio': opts['postprocessors']=[dict(key='FFmpegExtractAudio',preferredcodec=fmt,preferredquality='192')]
    def mute(path):
        tmp=path+'.silent'+pathlib.Path(path).suffix
        subprocess.run([ff,'-nostdin','-v','error','-y','-i',path,'-map','0:v:0','-c','copy','-an',tmp],check=True)
        os.replace(tmp,path)
    if mode=='Stumm':opts['post_hooks']=[mute]
    with yt_dlp.YoutubeDL(opts) as y:
        return y.download([url])
if __name__=='__main__': sys.exit(main(*sys.argv[1:]))
