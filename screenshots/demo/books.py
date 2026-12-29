"""Builds the demo library: public domain books from Standard Ebooks (CC0) and made-up newspapers."""
import datetime, pathlib, shutil, subprocess, sys, tempfile, zipfile

src, out = map(pathlib.Path, sys.argv[1:])
(out / "News").mkdir(parents=True, exist_ok=True)


def pack(folder, target):
    with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as z:
        z.write(folder / "mimetype", "mimetype", zipfile.ZIP_STORED)
        for f in sorted(folder.rglob("*")):
            if f.is_file() and f.name != "mimetype":
                z.write(f, f.relative_to(folder))


for repo in sorted(src.iterdir()):
    with tempfile.TemporaryDirectory() as tmp:
        book = pathlib.Path(tmp) / "book"
        shutil.copytree(repo / "src", book)
        images = book / "epub/images"
        shutil.copy(repo / "images/cover.jpg", images / "cover.jpg")
        subprocess.run(["rsvg-convert", "-w", "700", images / "cover.svg", "-o", f"{tmp}/cover.png"], check=True)
        subprocess.run(["convert", f"{tmp}/cover.png", "-quality", "88", images / "cover.jpg"], check=True)
        (images / "cover.svg").unlink()
        opf = book / "epub/content.opf"
        opf.write_text(opf.read_text().replace(
            'href="images/cover.svg" id="cover.svg" media-type="image/svg+xml"',
            'href="images/cover.jpg" id="cover.jpg" media-type="image/jpeg"'))
        pack(book, out / f"{repo.name.split('_')[1]}.epub")

CONTAINER = """<?xml version="1.0"?><container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
<rootfiles><rootfile full-path="content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>"""
OPF = """<?xml version="1.0"?><package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="id">
<metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:identifier id="id">{title}</dc:identifier>
<dc:title>{title}</dc:title><dc:creator>{name}</dc:creator><dc:language>en</dc:language></metadata>
<manifest><item id="c" href="cover.jpg" media-type="image/jpeg" properties="cover-image"/>
<item id="t" href="text.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="t"/></spine></package>"""
TEXT = """<html xmlns="http://www.w3.org/1999/xhtml"><head><title>{title}</title></head><body><h1>{title}</h1>{body}</body></html>"""

today = datetime.date.today()
papers = [("The Daily Example", d, "#ffffff", "#111111") for d in range(3)] + [("Example Weekly", d, "#1f4e5f", "#ffffff") for d in (2, 9)]
for name, days, back, ink in papers:
    date = today - datetime.timedelta(days=days)
    title = f"{name} ({date})"
    with tempfile.TemporaryDirectory() as tmp:
        paper = pathlib.Path(tmp)
        lines = [f"rectangle {x},{y} {x + 270},{y + 9}" for x in (50, 380) for y in range(640, 980, 26)]
        subprocess.run(["convert", "-size", "700x1050", f"xc:{back}", "-fill", ink, "-font", "DejaVu-Serif-Bold",
                        "-gravity", "north", "-pointsize", "62", "-annotate", "+0+60", name,
                        "-font", "DejaVu-Serif", "-pointsize", "30", "-annotate", "+0+150", f"{date:%A} {date.day} {date:%B}",
                        "-gravity", "northwest", "-draw", "rectangle 50,205 650,209", "-fill", "#9aa5a8",
                        "-draw", "rectangle 50,240 650,600", "-draw", " ".join(lines), paper / "cover.jpg"], check=True)
        (paper / "META-INF").mkdir()
        (paper / "META-INF/container.xml").write_text(CONTAINER)
        (paper / "mimetype").write_text("application/epub+zip")
        (paper / "content.opf").write_text(OPF.format(title=title, name=name))
        (paper / "text.xhtml").write_text(TEXT.format(title=title, body="<p>Nothing happened today.</p>" * 200))
        pack(paper, out / "News" / f"{title}.epub")
