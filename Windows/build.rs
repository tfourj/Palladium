use std::{env, fs, path::PathBuf, process::Command};

fn main() {
    println!("cargo:rerun-if-changed=assets/Palladium.ico");
    println!("cargo:rerun-if-changed=Palladium.rc");
    println!("cargo:rerun-if-env-changed=RC");
    if env::var("CARGO_CFG_TARGET_OS").as_deref() != Ok("windows") {
        return;
    }
    let sdk = PathBuf::from(env::var_os("ProgramFiles(x86)").unwrap()).join("Windows Kits/10/bin");
    let rc = env::var_os("RC")
        .map(PathBuf::from)
        .or_else(|| {
            fs::read_dir(sdk)
                .ok()?
                .flatten()
                .map(|entry| entry.path().join("x64/rc.exe"))
                .filter(|p| p.is_file())
                .max()
        })
        .expect("Windows SDK rc.exe required");
    let res = PathBuf::from(env::var_os("OUT_DIR").unwrap()).join("Palladium.res");
    let status = Command::new(rc)
        .args(["/nologo", "/fo"])
        .arg(&res)
        .arg("Palladium.rc")
        .status()
        .expect("Cannot run rc.exe");
    assert!(status.success(), "Icon resource build failed");
    println!("cargo:rustc-link-arg-bin=Palladium={}", res.display());
}
