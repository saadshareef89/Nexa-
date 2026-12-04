"""
NEXA V1 Custom-Location Desktop Installer
Lets the user pick any custom folder (non-C: default when available), installs Nexa.exe + runtime data,
creates NexaWorkspace inside that exact folder, and creates a Desktop shortcut with the Nexa V1 icon.
"""
import os, shutil, string, subprocess, sys, threading, zipfile
from pathlib import Path
from payload import install_payload

from PySide6.QtCore import Qt, Signal
from PySide6.QtGui import QIcon, QPixmap
from PySide6.QtWidgets import (
    QApplication,
    QCheckBox,
    QFileDialog,
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QMessageBox,
    QProgressBar,
    QPushButton,
    QVBoxLayout,
    QWidget,
)


def _resource_path(rel: str) -> Path:
    base = Path(getattr(sys, "_MEIPASS", Path(__file__).resolve().parent.parent))
    return base / rel


def _default_install_dir() -> str:
    for letter in ("D", "E", "F", "G"):
        if letter in string.ascii_uppercase and Path(f"{letter}:\\").exists():
            return f"{letter}:\\Nexa"
    return str(Path.home() / "Nexa")


def _create_desktop_shortcut(target_exe: Path, work_dir: Path, icon_path: Path) -> None:
    desktop = Path(os.path.join(os.environ.get("USERPROFILE", str(Path.home())), "Desktop"))
    lnk = desktop / "Nexa.lnk"
    ps = (
        f"$ws = New-Object -ComObject WScript.Shell; "
        f"$s = $ws.CreateShortcut('{str(lnk).replace(chr(39), chr(39)*2)}'); "
        f"$s.TargetPath = '{str(target_exe).replace(chr(39), chr(39)*2)}'; "
        f"$s.WorkingDirectory = '{str(work_dir).replace(chr(39), chr(39)*2)}'; "
        f"$s.IconLocation = '{str(icon_path).replace(chr(39), chr(39)*2)}'; "
        f"$s.Description = 'Nexa V1 AI Desktop Companion'; "
        f"$s.Save()"
    )
    cf = getattr(subprocess, "CREATE_NO_WINDOW", 0)
    subprocess.run(["powershell", "-NoProfile", "-Command", ps], check=True, creationflags=cf)


class NexaInstallerWindow(QWidget):
    progress = Signal(int, str)
    finished_ok = Signal(str)
    failed = Signal(str)

    def __init__(self):
        super().__init__()
        self.setWindowTitle("NEXA V1 Setup")
        self.setFixedSize(500, 340)
        ico = _resource_path("nexa_logo.ico")
        if not ico.exists():
            ico = _resource_path("assets/nexa_logo.ico")
        if ico.exists():
            self.setWindowIcon(QIcon(str(ico)))

        self.setStyleSheet(
            "QWidget { background: #121524; color: #eef2ff; font-family: 'Segoe UI', system-ui, sans-serif; }"
            "QLineEdit { background: #1b2038; border: 1px solid #3a4673; border-radius: 10px; padding: 8px 10px; color: #f8fafc; font-size: 12px; }"
            "QPushButton { background: #263154; border: 1px solid #495a8f; border-radius: 10px; padding: 8px 14px; font-weight: 600; color: #e2e8f0; }"
            "QPushButton:hover { background: #334270; }"
            "QProgressBar { background: #1b2038; border: 1px solid #334168; border-radius: 8px; text-align: center; height: 18px; }"
            "QProgressBar::chunk { background: qlineargradient(x1:0,y1:0,x2:1,y2:0, stop:0 #7dd3fc, stop:1 #8ef0c0); border-radius: 7px; }"
        )

        lay = QVBoxLayout(self); lay.setContentsMargins(22, 20, 22, 20); lay.setSpacing(12)

        hdr = QHBoxLayout(); hdr.setSpacing(14)
        lbl_logo = QLabel(); lbl_logo.setFixedSize(64, 64)
        png = _resource_path("nexa_logo.png")
        if not png.exists():
            png = _resource_path("assets/nexa_logo.png")
        if png.exists():
            lbl_logo.setPixmap(QPixmap(str(png)).scaled(64, 64, Qt.KeepAspectRatio, Qt.SmoothTransformation))
        hdr.addWidget(lbl_logo)

        title_col = QVBoxLayout(); title_col.setSpacing(3)
        t1 = QLabel("Install NEXA V1"); t1.setStyleSheet("font-size: 19px; font-weight: 800; color: #f8fafc;")
        t2 = QLabel("Choose where to install Nexa. Your NexaWorkspace will stay inside that folder."); t2.setWordWrap(True)
        t2.setStyleSheet("font-size: 11.5px; color: #94a3b8;")
        title_col.addWidget(t1); title_col.addWidget(t2)
        hdr.addLayout(title_col, 1)
        lay.addLayout(hdr)

        lbl_loc = QLabel("Install Location (Custom Folder):"); lbl_loc.setStyleSheet("font-size: 11.5px; font-weight: 600; color: #cbd5e1;")
        lay.addWidget(lbl_loc)

        loc_row = QHBoxLayout(); loc_row.setSpacing(8)
        self.ed_path = QLineEdit(_default_install_dir())
        b_browse = QPushButton("Browse..."); b_browse.clicked.connect(self._browse)
        loc_row.addWidget(self.ed_path, 1); loc_row.addWidget(b_browse)
        lay.addLayout(loc_row)

        self.chk_desktop = QCheckBox("Create Desktop Shortcut (Nexa)")
        self.chk_desktop.setChecked(True)
        self.chk_launch = QCheckBox("Launch Nexa V1 after installation")
        self.chk_launch.setChecked(True)
        lay.addWidget(self.chk_desktop); lay.addWidget(self.chk_launch)

        self.pbar = QProgressBar(); self.pbar.setRange(0, 100); self.pbar.setValue(0)
        self.lbl_status = QLabel("Ready to install."); self.lbl_status.setStyleSheet("font-size: 11px; color: #9be8f5;")
        lay.addWidget(self.pbar); lay.addWidget(self.lbl_status)

        btn_row = QHBoxLayout(); btn_row.addStretch(1)
        self.b_install = QPushButton("Install NEXA V1")
        self.b_install.setStyleSheet("QPushButton { background: qlineargradient(x1:0,y1:0,x2:1,y2:0, stop:0 #7dd3fc, stop:1 #8ef0c0); color: #0f172a; border: none; padding: 9px 22px; font-weight: 800; }")
        self.b_install.clicked.connect(self._start_install)
        btn_row.addWidget(self.b_install)
        lay.addLayout(btn_row)

        self.progress.connect(self._on_progress)
        self.finished_ok.connect(self._on_done)
        self.failed.connect(self._on_err)

    def _browse(self) -> None:
        d = QFileDialog.getExistingDirectory(self, "Select Install Folder", self.ed_path.text().strip() or _default_install_dir())
        if d:
            p = Path(d)
            if p.name.lower() != "nexa":
                p = p / "Nexa"
            self.ed_path.setText(str(p))

    def _on_progress(self, pct: int, msg: str) -> None:
        self.pbar.setValue(pct); self.lbl_status.setText(msg)

    def _on_done(self, exe_path: str) -> None:
        self.b_install.setEnabled(True)
        self.b_install.setText("Done")
        self.lbl_status.setText(f"Installed to {Path(exe_path).parent}")
        if self.chk_launch.isChecked():
            subprocess.Popen([exe_path], cwd=str(Path(exe_path).parent))
            self.close()
        else:
            QMessageBox.information(self, "NEXA V1 Installed", f"Nexa V1 installed cleanly to:\n{Path(exe_path).parent}\n\nWorkspace: {Path(exe_path).parent / 'NexaWorkspace'}")

    def _on_err(self, err: str) -> None:
        self.b_install.setEnabled(True)
        self.lbl_status.setText("Installation failed.")
        QMessageBox.critical(self, "Install Error", err)

    def _start_install(self) -> None:
        raw = self.ed_path.text().strip()
        dest = Path(raw)
        if not raw or not dest.is_absolute() or dest == Path(dest.anchor):
            QMessageBox.warning(self, "Invalid Path", "Please choose an install folder."); return
        self.b_install.setEnabled(False)
        make_lnk = self.chk_desktop.isChecked()

        def worker():
            try:
                self.progress.emit(5, f"Preparing {dest} ...")
                exe_path = install_payload(_resource_path("payload.zip"), dest, self.progress.emit)
                ico_path = dest / "assets" / "nexa_logo.ico"
                if make_lnk and exe_path.exists():
                    self.progress.emit(95, "Creating Desktop shortcut...")
                    _create_desktop_shortcut(exe_path, dest, ico_path)

                self.progress.emit(100, "Installation complete!")
                self.finished_ok.emit(str(exe_path))
            except Exception as e:
                self.failed.emit(str(e))

        threading.Thread(target=worker, daemon=True).start()


if __name__ == "__main__" and sys.argv[1:] == ["--verify-payload"]:
    import tempfile
    with tempfile.TemporaryDirectory(prefix="Nexa-V1-check-") as temp:
        exe = install_payload(_resource_path("payload.zip"), Path(temp) / "Nexa", lambda *_: None)
        test = subprocess.run([str(exe), "--self-test"], cwd=exe.parent, timeout=120,
                              creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
        if test.returncode and (exe.parent / "self-test-error.log").exists():
            import tempfile
            shutil.copy2(exe.parent / "self-test-error.log", Path(tempfile.gettempdir()) / "nexa-v1-verification.log")
        sys.exit(test.returncode)
elif __name__ == "__main__":
    app = QApplication(sys.argv)
    w = NexaInstallerWindow()
    w.show()
    sys.exit(app.exec())
