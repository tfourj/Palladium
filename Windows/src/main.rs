#![windows_subsystem = "windows"]
mod glass;
use rune::{
    App, AppHandle, AppSpec, Cx, Drag, El, Icon, Image, ImageCache, Phase, ScrollSpec, Spring,
    TextEdit, TextStyle, Tx, col, color::Color, el, icon, row, text, text_input,
};
use std::collections::VecDeque;
use std::{
    fs,
    io::{BufRead, BufReader},
    os::windows::{io::AsRawHandle, process::CommandExt},
    path::PathBuf,
    process::{Command, Stdio},
    sync::{
        Arc,
        atomic::{AtomicBool, Ordering},
    },
    thread,
    time::Duration,
};
const MODES: [&str; 4] = ["Video", "Stumm", "Audio", "Galerie"];
const HEIGHTS: [&str; 7] = ["Beste", "2160", "1440", "1080", "720", "480", "360"];
const FORMATS: [&str; 5] = ["mp3", "m4a", "flac", "opus", "wav"];
fn root() -> PathBuf {
    #[cfg(test)]
    return PathBuf::from(env!("CARGO_MANIFEST_DIR"));
    #[cfg(not(test))]
    std::env::current_exe()
        .ok()
        .and_then(|exe| exe.parent()?.parent().map(std::path::Path::to_owned))
        .filter(|p| p.join("worker.py").is_file() && p.join("runtime/tools/ffmpeg.exe").is_file())
        .unwrap_or_default()
}
fn local() -> PathBuf {
    PathBuf::from(std::env::var_os("LOCALAPPDATA").unwrap_or_default())
}
fn config() -> PathBuf {
    local().join("PalladiumWindows/settings.txt")
}
#[derive(Clone)]
struct Job {
    url: String,
    mode: usize,
    opts: Prefs,
}
#[derive(Clone)]
struct Prefs {
    folder: String,
    cookie: String,
    height: usize,
    format: usize,
    flags: [bool; 3],
}
impl Default for Prefs {
    fn default() -> Self {
        let data = fs::read_to_string(config()).unwrap_or_default();
        let mut lines = data.trim_start_matches('\u{feff}').lines();
        let folder = lines
            .next()
            .filter(|x| !x.is_empty())
            .map(str::to_owned)
            .unwrap_or_else(|| {
                PathBuf::from(std::env::var_os("USERPROFILE").unwrap_or_default())
                    .join("Downloads/Palladium")
                    .display()
                    .to_string()
            });
        let h = lines.next().unwrap_or("");
        let fmt = lines.next().unwrap_or("");
        Self {
            folder,
            cookie: String::new(),
            height: HEIGHTS.iter().position(|&x| x == h).unwrap_or(0),
            format: FORMATS.iter().position(|&x| x == fmt).unwrap_or(0),
            flags: std::array::from_fn(|_| lines.next() == Some("True")),
        }
    }
}
impl Prefs {
    fn save(&self) -> std::io::Result<()> {
        let path = config();
        fs::create_dir_all(path.parent().unwrap())?;
        let flags = self
            .flags
            .map(|f| if f { "True" } else { "False" })
            .join("\n");
        fs::write(
            path,
            format!(
                "{}\n{}\n{}\n{}\n",
                self.folder, HEIGHTS[self.height], FORMATS[self.format], flags
            ),
        )
    }
}
type Handle = *mut std::ffi::c_void;
#[link(name = "kernel32")]
unsafe extern "system" {
    fn CreateJobObjectW(attr: Handle, name: *const u16) -> Handle;
    fn AssignProcessToJobObject(job: Handle, process: Handle) -> i32;
    fn SetInformationJobObject(job: Handle, class: u32, info: Handle, size: u32) -> i32;
    fn TerminateJobObject(job: Handle, code: u32) -> i32;
    fn CloseHandle(h: Handle) -> i32;
}
struct ChildGroup(Handle);
impl Drop for ChildGroup {
    fn drop(&mut self) {
        unsafe {
            CloseHandle(self.0);
        }
    }
}
impl ChildGroup {
    fn new() -> std::io::Result<Self> {
        // JOBOBJECT_EXTENDED_LIMIT_INFORMATION, Windows x64, KILL_ON_JOB_CLOSE.
        unsafe {
            let handle = CreateJobObjectW(std::ptr::null_mut(), std::ptr::null());
            if handle.is_null() {
                return Err(std::io::Error::last_os_error());
            }
            let group = Self(handle);
            let mut limits = [0u64; 18];
            limits[2] = 0x2000;
            if SetInformationJobObject(handle, 9, limits.as_mut_ptr().cast(), 144) == 0 {
                return Err(std::io::Error::last_os_error());
            }
            Ok(group)
        }
    }
}
fn execute(
    job: Job,
    stop: Arc<AtomicBool>,
    emit: impl Fn(String) + Send + Sync + 'static,
) -> std::io::Result<bool> {
    let base = root();
    if base.as_os_str().is_empty() {
        return Err(std::io::Error::other("Palladium-Laufzeit fehlt"));
    }
    let group = ChildGroup::new()?;
    let p = job.opts;
    let mut child = Command::new(base.join("runtime/Scripts/python.exe"))
        .current_dir(&base)
        .args([
            "-I",
            "-u",
            "-X",
            "utf8",
            "worker.py",
            MODES[job.mode],
            HEIGHTS[p.height],
            FORMATS[p.format],
        ])
        .args(p.flags.map(|x| if x { "1" } else { "0" }))
        .args([p.folder, p.cookie, job.url])
        .stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .creation_flags(0x08000000)
        .spawn()?;
    if unsafe { AssignProcessToJobObject(group.0, child.as_raw_handle()) } == 0 {
        let error = std::io::Error::last_os_error();
        let _ = child.kill();
        let _ = child.wait();
        return Err(error);
    }
    let out = child.stdout.take().unwrap();
    let err = child.stderr.take().unwrap();
    let emit = Arc::new(emit);
    let read = move |pipe: Box<dyn std::io::Read + Send>| {
        let cb = emit.clone();
        thread::spawn(move || {
            for line in BufReader::new(pipe).lines().map_while(Result::ok) {
                cb(line)
            }
        })
    };
    let a = read(Box::new(out));
    let b = read(Box::new(err));
    let ok = loop {
        if stop.load(Ordering::Relaxed) {
            unsafe {
                TerminateJobObject(group.0, 1);
            }
            break child.wait()?.success();
        }
        if let Some(status) = child.try_wait()? {
            break status.success();
        }
        thread::sleep(Duration::from_millis(60));
    };
    drop(group);
    let _ = a.join();
    let _ = b.join();
    Ok(ok)
}

const BLUE: u32 = 0x22b3ff;
const FG: u32 = 0xf5f6fa;
const DIM: u32 = 0xb1b3bf;
const CARD: u32 = 0x222328;
const FIELD: u32 = 0x393a40;
fn c(hex: u32) -> Color {
    let ch = |n: u32| rune::color::srgb_decode(((hex >> n) & 255) as f32 / 255.);
    Color {
        r: ch(16),
        g: ch(8),
        b: ch(0),
        a: 1.,
    }
}
fn txt(s: impl rune::IntoTextStr, size: f32, weight: f32, color: u32) -> El {
    text(s).font(TextStyle::new(size, weight)).color(c(color))
}
fn btn(label: &str) -> El {
    el().role("button")
        .label(label.to_owned())
        .focusable(true)
        .h(38.)
        .px(10.)
        .center()
        .fill(c(FIELD))
        .radius(9.)
        .press_scale(0.96)
        .child(txt(label.to_owned(), 14., 500., FG))
}
fn gap() -> El {
    el().grow(1.)
}
struct State {
    app: AppHandle<State>,
    prefs: Prefs,
    mode: usize,
    page: usize,
    url: TextEdit,
    details: bool,
    history_open: bool,
    history: VecDeque<String>,
    queue: VecDeque<Job>,
    cancel: Option<Arc<AtomicBool>>,
    progress: u8,
    status: String,
    logs: VecDeque<String>,
    files: Vec<String>,
    pointer: Option<(bool, f32)>,
    cache: Option<ImageCache>,
    logo: Option<Image>,
}
impl State {
    fn new(app: AppHandle<State>) -> Self {
        Self {
            app,
            prefs: Prefs::default(),
            mode: 0,
            page: 0,
            url: TextEdit::new(""),
            details: false,
            history_open: false,
            history: VecDeque::new(),
            queue: VecDeque::new(),
            cancel: None,
            progress: 0,
            status: String::new(),
            logs: VecDeque::new(),
            files: vec![],
            pointer: None,
            cache: None,
            logo: None,
        }
    }
    fn save(&mut self) {
        if let Err(e) = self.prefs.save() {
            self.status = e.to_string()
        }
    }
    fn submit(&mut self) {
        let url = self.url.text.trim().to_owned();
        if !["https://", "http://"].iter().any(|p| {
            url.strip_prefix(p)
                .is_some_and(|x| !x.starts_with('/') && !x.is_empty())
        }) || url.chars().any(char::is_whitespace)
        {
            self.status = "Bitte einen HTTP- oder HTTPS-Link eingeben.".into();
            return;
        }
        self.history.retain(|v| *v != url);
        self.history.push_front(url.clone());
        self.history.truncate(25);
        self.queue.push_back(Job {
            url,
            mode: self.mode,
            opts: self.prefs.clone(),
        });
        self.url = TextEdit::new("");
        self.history_open = false;
        self.start()
    }
    fn log(&mut self, line: String) {
        if let Some(val) = line.strip_prefix("@ ") {
            self.progress = val.parse::<u32>().unwrap_or(0).min(100) as u8;
            return;
        }
        if !line.starts_with("[download]") || !line.contains('%') {
            self.logs.push_back(line);
            if self.logs.len() > 350 {
                self.logs.pop_front();
            }
        }
    }
    fn start(&mut self) {
        if self.cancel.is_some() {
            return;
        }
        let Some(job) = self.queue.pop_front() else {
            return;
        };
        self.status = format!("{} wird geladen", MODES[job.mode]);
        self.progress = 0;
        let token = Arc::new(AtomicBool::new(false));
        self.cancel = Some(token.clone());
        let ui = self.app.clone();
        thread::spawn(move || {
            let updates = ui.clone();
            let result = execute(job, token.clone(), move |line| {
                updates.update(move |s, tx| {
                    tx.instant();
                    s.log(line)
                })
            });
            ui.update(move |s, _| {
                s.cancel = None;
                s.status = if token.load(Ordering::Relaxed) {
                    "Abgebrochen".to_owned()
                } else {
                    match result {
                        Ok(true) => {
                            s.progress = 100;
                            "Download abgeschlossen".into()
                        }
                        Ok(false) => "Fehler · Siehe Konsole".into(),
                        Err(e) => e.to_string(),
                    }
                };
                if s.page == 1 {
                    s.refresh()
                }
                s.start()
            });
        });
    }
    fn refresh(&mut self) {
        let folder = self.prefs.folder.clone();
        let ui = self.app.clone();
        thread::spawn(move || {
            let base = PathBuf::from(&folder);
            let mut paths = vec![base.clone()];
            let mut files = vec![];
            while let Some(dir) = paths.pop() {
                for item in fs::read_dir(dir).into_iter().flatten().flatten() {
                    let Ok(info) = item.metadata() else { continue };
                    if info.is_symlink()
                        || std::os::windows::fs::MetadataExt::file_attributes(&info) & 0x400 != 0
                    {
                        continue;
                    }
                    if info.is_dir() {
                        paths.push(item.path())
                    } else if let Ok(t) = info.modified() {
                        files.push((t, item.path()))
                    }
                }
            }
            files.sort_unstable_by(|a, b| b.0.cmp(&a.0));
            let result = files
                .into_iter()
                .take(500)
                .map(|(_, p)| p.strip_prefix(&base).unwrap_or(&p).display().to_string())
                .collect();
            ui.update(move |s, _| {
                if s.prefs.folder == folder {
                    s.files = result
                }
            });
        });
    }
    fn select(&mut self, nav: bool, i: usize) {
        if nav {
            self.page = i;
            if i == 1 {
                self.refresh()
            }
        } else {
            self.mode = i;
            if i == 3 {
                self.details = false
            }
        }
    }
}
macro_rules! symbol{($name:literal,$path:literal)=>{Icon{name:$name,view:24.,body:concat!("<path fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.8\" stroke-linecap=\"round\" stroke-linejoin=\"round\" d=\"",$path,"\"/>")}}}
static SYMBOLS: [Icon; 8] = [
    symbol!(
        "down",
        "M12 2 A10 10 0 1 1 11.99 2 M12 7V17 M8 13L12 17L16 13"
    ),
    symbol!(
        "files",
        "M2 13L6 4H18L22 13V20H2Z M2 13H8L10 16H14L16 13H22"
    ),
    symbol!(
        "settings",
        "M2 5H6 M10 5H22 M2 12H14 M18 12H22 M2 19H6 M10 19H22 M6 5a2 2 0 1 1 4 0a2 2 0 1 1 -4 0 M14 12a2 2 0 1 1 4 0a2 2 0 1 1 -4 0 M6 19a2 2 0 1 1 4 0a2 2 0 1 1 -4 0"
    ),
    symbol!("console", "M2 4H22V20H2Z M6 9L9 12L6 15 M12 15H17"),
    symbol!("history", "M12 2A10 10 0 1 1 11.99 2 M12 6V12H7"),
    symbol!("paste", "M7 6H4V22H17V18 M9 2H16L21 7V17H9Z M16 2V7H21"),
    symbol!("arrow", "M4 8L12 16L20 8"),
    symbol!("close", "M6 6L18 18 M6 18L18 6"),
];
fn sym(index: usize, size: f32, color: u32) -> El {
    icon(&SYMBOLS[index], size).color(c(color))
}
fn bar(s: &State, nav: bool, w: f32) -> El {
    let titles = if nav {
        ["Download", "Downloads", "Einstellungen", "Konsole"]
    } else {
        MODES
    };
    let chosen = if nav { s.page } else { s.mode };
    let h = if nav { 62. } else { 34. };
    let pad = if nav { 5. } else { 2. };
    let slot = (w - 2. * pad) / 4.;
    let point = s.pointer.filter(|x| x.0 == nav).map(|x| x.1);
    let at = point.unwrap_or(chosen as f32);
    let held = point.is_some();
    let active = at.round() as usize;
    let spring = Spring::new(0.32, 0.12);
    let mut base = el()
        .key(if nav { "navigation" } else { "modes" })
        .size(w, h)
        .radius(h / 2.)
        .fill(c(if nav { 0x1b1f29 } else { 0x34363c }))
        .border(1., c(0xffffff).alpha(0.1))
        .on_drag(move |s: &mut State, d: &mut Drag, tx: &mut Tx| {
            let pos = ((d.x - pad) / slot - 0.5).clamp(0., 3.);
            match d.phase {
                Phase::Down => s.pointer = Some((nav, pos.round())),
                Phase::Move => {
                    tx.instant();
                    s.pointer = Some((nav, pos));
                }
                Phase::Up => {
                    s.pointer = None;
                    if !d.cancelled() {
                        s.select(nav, pos.round() as usize)
                    }
                }
            }
        });
    let extra = if held { if nav { 8. } else { 5. } } else { 0. };
    let x = pad + slot * at - extra;
    let y = pad - extra * 0.75;
    let shape = |e: El| {
        e.absolute(x, y)
            .size(slot + 2. * extra, h - 2. * y)
            .radius((h - 2. * y) / 2.)
            .motion(spring)
    };
    base = base.child(
        shape(el().key("selection"))
            .fill(c(if nav { 0x414958 } else { 0x6a6d77 }))
            .border(1., c(0xffffff).alpha(0.14)),
    );
    for (i, name) in titles.iter().enumerate() {
        let color = if active == i && nav { BLUE } else { FG };
        let mut item = col()
            .absolute(pad + i as f32 * slot, 0.)
            .size(slot, h)
            .center()
            .gap(3.);
        if nav {
            item = item.child(sym(i, 22., color))
        }
        base = base.child(item.child(txt(*name, if nav { 11. } else { 13. }, 550., color)));
    }
    base.child(
        shape(rune::effect(10).key("refraction"))
            .effect_data([if held { 1. } else { 0.0 }, 0., 0., 0.])
            .effect_backdrop(true)
            .effect_bleed(7.),
    )
}

fn home(s: &State, w: f32) -> El {
    let mut head = col().w_full().center().gap(2.);
    if let Some(img) = &s.logo {
        head = head.child(el().size(56., 56.).pixels(img.pixels()))
    }
    head = head.child(txt("Palladium", 29., 700., FG)).child(
        el().key("history")
            .absolute(w - 40., 18.)
            .size(40., 40.)
            .radius(10.)
            .center()
            .fill(c(CARD))
            .child(sym(4, 21., FG))
            .on_press(|s: &mut State| s.history_open = !s.history_open),
    );
    let mut page = col().w_full().grow(1.).shrink().gap(12.).child(head);
    if s.history_open {
        let mut history = col()
            .key("links")
            .w_full()
            .grow(1.)
            .shrink()
            .scroll(ScrollSpec {
                stick_bottom: false,
            })
            .gap(5.)
            .child(txt("Verlauf dieser Sitzung", 14., 600., DIM));
        for u in &s.history {
            let url = u.clone();
            history = history.child(btn(&url.chars().take(43).collect::<String>()).on_press(
                move |s: &mut State| {
                    s.url = TextEdit::new(url.clone());
                    s.history_open = false
                },
            ))
        }
        page = page.child(history)
    } else {
        page = page.child(gap())
    }
    let mut card = col()
        .w_full()
        .padding(12.)
        .gap(10.)
        .fill(c(CARD))
        .radius(14.)
        .child(bar(s, false, w - 24.));
    if s.mode != 3 {
        card = card.child(
            row()
                .w_full()
                .h(56.)
                .px(12.)
                .center_y()
                .gap(12.)
                .radius(8.)
                .fill(c(FIELD))
                .child(sym(2, 20., BLUE))
                .child(
                    col()
                        .grow(1.)
                        .gap(2.)
                        .child(txt("Weitere Optionen", 15., 600., FG))
                        .child(txt("Qualität, Untertitel und Vorschaubild", 12., 400., DIM)),
                )
                .child(sym(6, 16., DIM))
                .on_press(|s: &mut State| s.details = !s.details),
        );
        if s.details {
            let mut controls = row().w_full().gap(5.);
            let options: &[&str] = if s.mode == 2 { &FORMATS } else { &HEIGHTS };
            for (i, opt) in options.iter().enumerate() {
                let checked = if s.mode == 2 {
                    s.prefs.format == i
                } else {
                    s.prefs.height == i
                };
                controls = controls.child(
                    el().h(30.)
                        .grow(1.)
                        .center()
                        .radius(7.)
                        .fill(c(if checked { 0x086cae } else { FIELD }))
                        .child(txt(*opt, 12., 500., FG))
                        .on_press(move |s: &mut State| {
                            if s.mode == 2 {
                                s.prefs.format = i
                            } else {
                                s.prefs.height = i
                            }
                            s.save()
                        }),
                )
            }
            card = card.child(controls);
            let mut flags = row().gap(5.);
            for (i, opt) in ["Untertitel", "Vorschaubild", "Playlist"]
                .iter()
                .enumerate()
            {
                flags = flags.child(
                    btn(opt)
                        .grow(1.)
                        .fill(c(if s.prefs.flags[i] { 0x086cae } else { FIELD }))
                        .on_press(move |s: &mut State| {
                            s.prefs.flags[i] ^= true;
                            s.save()
                        }),
                )
            }
            card = card.child(flags)
        }
    } else {
        card = card.child(
            col()
                .w_full()
                .h(56.)
                .px(12.)
                .center()
                .gap(2.)
                .radius(8.)
                .fill(c(FIELD))
                .child(txt("Galerie", 15., 600., FG))
                .child(txt("Originaldateien mit gallery-dl", 12., 400., DIM)),
        )
    }
    let empty = s.url.text.trim().is_empty();
    let field = text_input(&s.url, TextStyle::new(15., 400.))
        .key("url")
        .label("Medien-URL")
        .placeholder("Medien-URL eingeben", c(DIM))
        .color(c(FG))
        .grow(1.)
        .shrink()
        .h(42.)
        .padding(10.)
        .radius(7.)
        .fill(c(0x484a51))
        .on_edit(|s: &mut State| &mut s.url)
        .on_submit(|s: &mut State, _| s.submit());
    let paste = el()
        .size(42., 42.)
        .radius(7.)
        .fill(c(0x484a51))
        .center()
        .child(sym(if empty { 5 } else { 7 }, 20., FG))
        .on_press(|s: &mut State, tx: &mut Tx| {
            if s.url.text.trim().is_empty() {
                tx.read_clipboard(|s: &mut State, data, _| {
                    s.url = TextEdit::new(data.text().trim().to_owned())
                })
            } else {
                s.url = TextEdit::new("")
            }
        });
    card = card.child(
        row()
            .w_full()
            .padding(8.)
            .gap(8.)
            .radius(8.)
            .fill(c(FIELD))
            .child(field)
            .child(paste),
    );
    let mut buttons = row().w_full().gap(3.).child(
        row()
            .key("go")
            .grow(1.)
            .h(55.)
            .center()
            .radius(28.)
            .gap(8.)
            .fill(c(if empty { 0x404249 } else { 0x008ae3 }))
            .child(sym(0, 20., if empty { DIM } else { FG }))
            .child(txt(
                if s.cancel.is_some() {
                    "Einreihen"
                } else {
                    "Herunterladen"
                },
                16.,
                600.,
                if empty { DIM } else { FG },
            ))
            .on_press(|s: &mut State| s.submit()),
    );
    if s.mode != 3 {
        buttons = buttons.child(
            el().size(60., 55.)
                .center()
                .radius(28.)
                .fill(c(0x404249))
                .child(sym(6, 21., FG))
                .on_press(|s: &mut State| {
                    s.details = !s.details;
                }),
        )
    }
    page.child(card.child(buttons))
}
fn view(s: &State, cx: &mut Cx<State>) -> El {
    let w = (cx.window_size().0 - 40.).clamp(340., 600.);
    let mut root = col().w_full().h_full().center().fill(c(0x090b11)).py(20.);
    let mut body = col().w(w).h_full().gap(15.);
    if s.page == 0 {
        body = body.child(home(s, w))
    } else {
        let mut page = col().w_full().grow(1.).shrink().gap(14.).child(txt(
            ["", "Downloads", "Einstellungen", "Konsole"][s.page],
            28.,
            700.,
            FG,
        ));
        match s.page {
            1 => {
                let mut files = col()
                    .key("files")
                    .w_full()
                    .grow(1.)
                    .shrink()
                    .scroll(ScrollSpec {
                        stick_bottom: false,
                    })
                    .gap(5.);
                if s.files.is_empty() {
                    files = files.child(txt("Noch keine Downloads", 15., 400., DIM))
                }
                for path in &s.files {
                    files = files.child(txt(path.clone(), 14., 400., FG).w_full().wrap())
                }
                page = page.child(files).child(btn("Ordnerpfad kopieren").on_press(
                    |s: &mut State, tx: &mut Tx| {
                        tx.copy(s.prefs.folder.clone());
                        s.status = "Pfad kopiert".into()
                    },
                ))
            }
            2 => {
                for cookie in [false, true] {
                    let mut section = col()
                        .w_full()
                        .padding(15.)
                        .radius(14.)
                        .gap(12.)
                        .fill(c(CARD))
                        .child(txt(
                            if cookie {
                                "Cookies im Netscape-Format"
                            } else {
                                "Speicherort"
                            },
                            16.,
                            600.,
                            FG,
                        ))
                        .child(
                            txt(
                                if cookie && s.prefs.cookie.is_empty() {
                                    "Keine Datei".into()
                                } else if cookie {
                                    s.prefs.cookie.clone()
                                } else {
                                    s.prefs.folder.clone()
                                },
                                14.,
                                400.,
                                DIM,
                            )
                            .w_full()
                            .wrap(),
                        );
                    section = section.child(
                        btn(if cookie {
                            "Datei auswählen"
                        } else {
                            "Ordner auswählen"
                        })
                        .on_press(move |_: &mut State, tx: &mut Tx| {
                            if cookie {
                                tx.open_file(Default::default(), |s: &mut State, res, _| {
                                    if let Ok(Some(path)) = res {
                                        s.prefs.cookie = path.display().to_string()
                                    }
                                })
                            } else {
                                tx.open_folder(Default::default(), |s: &mut State, res, _| {
                                    if let Ok(Some(path)) = res {
                                        s.prefs.folder = path.display().to_string();
                                        s.save()
                                    }
                                })
                            }
                        }),
                    );
                    if cookie {
                        section = section.child(
                            btn("Entfernen").on_press(|s: &mut State| s.prefs.cookie.clear()),
                        )
                    }
                    page = page.child(section)
                }
                page=page.child(txt("Palladium für Windows  ·  Rust + Rune\nNach Palladium von TfourJ  ·  GPLv3\n\nyt-dlp  ·  gallery-dl  ·  FFmpeg\nCookies gelten für diese Sitzung und können von den Werkzeugen aktualisiert werden.",14.,400.,DIM).w_full().wrap())
            }
            _ => {
                let mut log = col()
                    .key("logs")
                    .w_full()
                    .grow(1.)
                    .shrink()
                    .padding(12.)
                    .radius(12.)
                    .fill(c(CARD))
                    .scroll(ScrollSpec { stick_bottom: true });
                for line in &s.logs {
                    log = log.child(txt(line.clone(), 12., 400., FG).w_full().wrap())
                }
                page = page.child(log)
            }
        }
        body = body.child(page)
    }
    if !s.status.is_empty() {
        let mut line = row()
            .w_full()
            .center_y()
            .gap(6.)
            .child(txt(s.status.clone(), 13., 500., DIM).grow(1.).shrink());
        if s.cancel.is_some() {
            line = line
                .child(txt(
                    format!("{}% · {} warten", s.progress, s.queue.len()),
                    12.,
                    500.,
                    BLUE,
                ))
                .child(btn("Abbrechen").on_press(|s: &mut State| {
                    if let Some(token) = &s.cancel {
                        token.store(true, Ordering::Relaxed)
                    }
                }))
        }
        body = body.child(line)
    }
    body = body.child(bar(s, true, w));
    root = root.child(body);
    root
}
fn main() {
    #[cfg(windows)]
    rune::set_app_icon_resource(101);
    let mut spec = AppSpec::new("Palladium", (460., 810.), || unreachable!(), view);
    spec.setup = Some(|s: &mut State, waker| {
        let cache = s.cache.insert(ImageCache::new(waker));
        s.logo = Some(cache.load(&include_bytes!("../../Palladium/Resources/Assets.xcassets/palladium_dark.imageset/palladium_dark.png")[..]))
    });
    let app = App::new(spec).compositor(glass::Gfx::default());
    let handle = app.handle();
    app.init(move || State::new(handle.clone())).run()
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    #[ignore]
    fn local_media() {
        let port: u16 = std::env::var("PALLADIUM_TEST_PORT")
            .unwrap()
            .parse()
            .unwrap();
        let tmp = PathBuf::from(std::env::var_os("PALLADIUM_TEST_DIR").unwrap());
        for mode in 0..4 {
            let ext = if mode == 3 { "png" } else { "mp4" };
            let opts = Prefs {
                folder: tmp.join(MODES[mode]).display().to_string(),
                height: 0,
                format: 0,
                cookie: String::new(),
                flags: [false; 3],
            };
            let job = Job {
                url: format!("http://127.0.0.1:{port}/sample.{ext}"),
                mode,
                opts,
            };
            assert!(
                execute(job, Arc::new(AtomicBool::new(false)), |line| eprintln!(
                    "{line}"
                ))
                .unwrap()
            );
        }
    }
}
