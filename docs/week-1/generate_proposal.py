from pathlib import Path
from xml.sax.saxutils import escape

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import (
    BaseDocTemplate,
    Frame,
    PageBreak,
    PageTemplate,
    Paragraph,
    Spacer,
)


ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "output" / "pdf" / "proposal-kasku-minggu-1.pdf"
OUTPUT.parent.mkdir(parents=True, exist_ok=True)


class ProposalDoc(BaseDocTemplate):
    def __init__(self, filename):
        super().__init__(filename, pagesize=A4, leftMargin=19 * mm,
                         rightMargin=19 * mm, topMargin=19 * mm,
                         bottomMargin=18 * mm, title="Proposal Proyek Akhir KasKu",
                         author="Abdul Khaliq Dzakwan, Aan Al Fadi dan Ahmad Ali Aulia")
        frame = Frame(self.leftMargin, self.bottomMargin, self.width, self.height,
                      id="main", leftPadding=0, rightPadding=0,
                      topPadding=0, bottomPadding=0)
        self.addPageTemplates(PageTemplate(id="all", frames=frame,
                                           onPage=self.draw_page))

    def draw_page(self, canvas, doc):
        canvas.saveState()
        canvas.setFillColor(colors.HexColor("#246B5A"))
        canvas.rect(0, A4[1] - 5 * mm, A4[0], 5 * mm, fill=1, stroke=0)
        canvas.setStrokeColor(colors.HexColor("#DDE5DF"))
        canvas.line(19 * mm, 14 * mm, A4[0] - 19 * mm, 14 * mm)
        canvas.setFillColor(colors.HexColor("#66736B"))
        canvas.setFont("Helvetica", 8)
        canvas.drawString(19 * mm, 9 * mm, "KasKu | Proposal Proyek Akhir")
        canvas.drawRightString(A4[0] - 19 * mm, 9 * mm, f"{doc.page} / 2")
        canvas.restoreState()


styles = getSampleStyleSheet()
styles.add(ParagraphStyle(name="TitleGreen", parent=styles["Title"],
    fontName="Helvetica-Bold", fontSize=22, leading=26,
    textColor=colors.HexColor("#173F35"), alignment=TA_CENTER,
    spaceAfter=5 * mm))
styles.add(ParagraphStyle(name="Subtitle", parent=styles["Normal"],
    fontSize=9, leading=13, textColor=colors.HexColor("#53645A"),
    alignment=TA_CENTER, spaceAfter=6 * mm))
styles.add(ParagraphStyle(name="SectionGreen", parent=styles["Heading2"],
    fontName="Helvetica-Bold", fontSize=11, leading=14,
    textColor=colors.HexColor("#246B5A"), spaceBefore=2.5 * mm,
    spaceAfter=1.2 * mm, keepWithNext=True))
styles.add(ParagraphStyle(name="BodyCompact", parent=styles["BodyText"],
    fontName="Helvetica", fontSize=8.6, leading=12.1,
    textColor=colors.HexColor("#27312C"), spaceAfter=2.3 * mm))
styles.add(ParagraphStyle(name="BulletCompact", parent=styles["BodyCompact"],
    leftIndent=4 * mm, firstLineIndent=-3 * mm, bulletIndent=0,
    spaceAfter=1.4 * mm))


def p(text, style="BodyCompact"):
    return Paragraph(text, styles[style])


story = [
    Spacer(1, 3 * mm),
    p("PROPOSAL PROYEK AKHIR", "Subtitle"),
    p("KasKu", "TitleGreen"),
    p("Aplikasi Keuangan Mahasiswa", "Subtitle"),
    p("<b>Nama:</b> Abdul Khaliq Dzakwan, Aan Al Fadi dan Ahmad Ali Aulia &nbsp;&nbsp; <b>Mata kuliah:</b> Pemrograman Mobile &nbsp;&nbsp; <b>Tahun:</b> 2026/2027", "Subtitle"),
    p("Latar belakang", "SectionGreen"),
    p("Mahasiswa yang merantau mengelola pemasukan bulanan untuk kebutuhan beragam, seperti makan, transportasi, tempat tinggal, dan kuliah. Catatan yang tersebar atau hanya mengandalkan ingatan membuat pengeluaran sulit dievaluasi. Koneksi internet juga tidak selalu tersedia saat transaksi perlu dicatat. KasKu dirancang sebagai pencatat keuangan sederhana yang tetap berguna saat offline."),
    p("Tujuan", "SectionGreen"),
    p("KasKu membantu mahasiswa mencatat pemasukan dan pengeluaran, memantau batas bulanan per kategori, serta memahami saldo dan distribusi pengeluaran. Data lokal menjadi dasar penggunaan tanpa jaringan; sinkronisasi akun melalui Firebase disiapkan pada tahap layanan cloud."),
    p("Ruang lingkup", "SectionGreen"),
    p("Fitur yang direncanakan meliputi CRUD transaksi dengan kategori, tanggal, catatan, dan mata uang; ringkasan saldo bulanan; laporan pengeluaran per kategori; filter bulan; anggaran bulanan dan peringatan saat terlampaui; kurs mata uang dari REST API publik; SQLite untuk penyimpanan lokal; autentikasi dan sinkronisasi Firestore; serta notifikasi."),
    p("Pengguna dan kebutuhan", "SectionGreen"),
    p("Pengguna utama adalah mahasiswa perantau yang ingin mengetahui ke mana uangnya digunakan. Kebutuhan dirangkum dalam 11 user story: mencatat pemasukan/pengeluaran, mengoreksi transaksi, melihat saldo, merinci kategori, membuat anggaran, menerima peringatan, mengganti bulan, mencatat offline, mengonversi mata uang asing, dan menyinkronkan data dengan aman. Kriteria penerimaan lengkap tersedia pada dokumen perancangan Minggu 1."),
    p("Rancangan pengalaman", "SectionGreen"),
    p("Navigasi utama terdiri atas Beranda, Transaksi, Anggaran, dan Laporan. Lima wireframe low-fidelity mencakup Beranda, Daftar Transaksi, Form Transaksi, Anggaran, dan Laporan. Setiap halaman memakai pemilih bulan yang konsisten; transaksi dapat dibuka untuk diedit; anggaran memperlihatkan realisasi terhadap batas."),
    PageBreak(),
    Spacer(1, 3 * mm),
    p("ARSITEKTUR DAN RENCANA", "Subtitle"),
    p("KasKu", "TitleGreen"),
    p("Fondasi Minggu 1 dan tahapan implementasi", "Subtitle"),
    p("Teknologi dan arsitektur", "SectionGreen"),
    p("Aplikasi dibuat dengan Flutter dan Dart. Provider mengelola state keuangan, pengaturan, serta kurs. SQLite menyimpan transaksi, kategori, dan anggaran pada perangkat. SharedPreferences menyimpan preferensi dan cache kurs. REST API publik menjadi sumber kurs. Firebase Authentication dan Cloud Firestore direncanakan sebagai lapisan akun dan sinkronisasi."),
    p("Model data", "SectionGreen"),
    p("SQLite memakai tabel <b>categories</b>, <b>transactions</b>, dan <b>budgets</b>. Transaksi menyimpan nilai mata uang asal, kode mata uang, ekuivalen IDR, kurs, tanggal, kategori, catatan, dan status sinkronisasi. Anggaran memiliki kendala unik bulan-kategori. Firestore memakai <b>users/{uid}</b> dan subkoleksi categories, transactions, serta budgets agar tiap pengguna hanya mengakses datanya sendiri. Detail kolom ada di dokumen kebutuhan."),
    p("Rencana pengerjaan", "SectionGreen"),
    p("<b>Minggu 1 - Perancangan dan fondasi:</b> user story, lima wireframe, model data lokal/cloud, proposal, struktur Flutter, navigasi, Provider, repository, pembuatan proyek Firebase, dan FlutterFire configure.", "BulletCompact"),
    p("<b>Minggu 2 - Layanan cloud dan kualitas kode:</b> Authentication, Firestore dengan Security Rules, sinkronisasi, FCM, unit/widget test, analisis statis, dan perbaikan aksesibilitas.", "BulletCompact"),
    p("<b>Minggu 3 - Penyelesaian:</b> uji offline-online, perbaikan bug, build release, README, video demo, dan laporan.", "BulletCompact"),
    p("Kriteria keberhasilan", "SectionGreen"),
    p("Pengguna dapat mengelola transaksi; saldo dan kategori bulan terpilih dihitung benar; realisasi anggaran mengikuti transaksi serta memberi peringatan saat melewati batas; data lokal tetap tersedia tanpa internet; kurs asing menunjukkan konversi; dan setelah layanan cloud aktif, data tersinkron hanya ke akun pemilik. Aplikasi lulus analisis dan tes otomatis serta dapat didemonstrasikan pada Android."),
    p("Batasan dan risiko", "SectionGreen"),
    p("Kurs publik bergantung pada layanan dan jaringan, sehingga cache dan status offline diperlukan. Sinkronisasi berisiko menghadapi perubahan dari beberapa perangkat; ID stabil, waktu pembaruan, dan tombstone penghapusan direncanakan. Pembuatan proyek Firebase memerlukan login pemilik akun dan Project ID unik. Proposal ini tidak menyatakan bahwa Firebase atau sinkronisasi cloud telah aktif."),
]

ProposalDoc(str(OUTPUT)).build(story)
print(OUTPUT)
