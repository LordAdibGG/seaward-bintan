import json
import os

levels_data = [
    {
        "id": "quiz_lvl_01",
        "level": 1,
        "judul": "Level 1: Pemula Laut",
        "badge_title": "Pemula Laut",
        "deskripsi": "Uji pengetahuan dasar tentang pengenalan biota laut, taksonomi umum, dan lingkungan perairan samudera.",
        "soal": [
            {
                "id": "q_01_01",
                "pertanyaan": "Apa sebutan ilmiah bagi seluruh makhluk hidup (hewan, tumbuhan, dan mikroorganisme) yang hidup di lingkungan perairan laut?",
                "pilihan": ["Biota Laut", "Fauna Daratan", "Flora Terestrial", "Bentos Danau"],
                "jawaban_benar": 0,
                "penjelasan": "Biota laut adalah seluruh kehidupan hayati yang mencakup tumbuhan, hewan, dan mikroorganisme yang mendiami kolom air atau dasar perairan laut."
            },
            {
                "id": "q_01_02",
                "pertanyaan": "Manakah di antara kelompok hewan laut berikut yang bernapas menggunakan paru-paru dan melahirkan anaknya?",
                "pilihan": ["Ikan Hiu Paus", "Penyu Sisik", "Duyung (Mamalia Laut)", "Ikan Kerapu"],
                "jawaban_benar": 2,
                "penjelasan": "Duyung adalah mamalia laut (ordo Sirenia). Seperti paus dan lumba-lumba, mereka bernapas dengan paru-paru dan melahirkan anak, bukan bertelur."
            },
            {
                "id": "q_01_03",
                "pertanyaan": "Apa perbedaan mendasar antara tumbuhan lamun (seagrass) dengan alga/rumput laut (seaweed)?",
                "pilihan": [
                    "Lamun memiliki akar, batang, daun sejati dan bunga, sedangkan alga bertubuh talus sederhana",
                    "Lamun hanya hidup di laut dalam tanpa sinar matahari",
                    "Alga adalah hewan, sedangkan lamun adalah tumbuhan",
                    "Tidak ada perbedaan sama sekali"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Lamun merupakan tumbuhan berbunga sejati (Angiospermae) dengan akar, batang, dan daun nyata. Rumput laut (alga) bertubuh talus tanpa akar atau pembuluh sejati."
            },
            {
                "id": "q_01_04",
                "pertanyaan": "Sebagian besar jenis ikan bernapas di dalam air mengambil oksigen terlarut menggunakan organ apa?",
                "pilihan": ["Paru-paru", "Insang", "Trakea", "Kulit"],
                "jawaban_benar": 1,
                "penjelasan": "Ikan memiliki insang berlembar-lembar tipis yang kaya akan pembuluh darah kapiler untuk menyaring oksigen yang terlarut di dalam air laut."
            },
            {
                "id": "q_01_05",
                "pertanyaan": "Apa fungsi utama sirip dada (pektoral) pada kebanyakan ikan laut?",
                "pilihan": [
                    "Mengatur kemudi arah, rem, dan menjaga keseimbangan gerak",
                    "Sebagai organ pendengaran bawah air",
                    "Untuk mencerna makanan",
                    "Untuk menghasilkan racun penyengat"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Sirip dada berfungsi sebagai kemudi arah, membantu manuver berbelok, berhenti (pengereman), dan menjaga keseimbangan posisi renang di kolom air."
            },
            {
                "id": "q_01_06",
                "pertanyaan": "Reptil laut manakah yang memiliki cangkang keras (karapas) dan harus naik ke pantai pasir daratan untuk bertelur?",
                "pilihan": ["Ular Laut", "Penyu Laut", "Buaya Muara", "Ikan Pari"],
                "jawaban_benar": 1,
                "penjelasan": "Penyu laut adalah reptil bercangkang keras yang hidup di laut tetapi wajib naik ke pantai pasir yang sunyi untuk menggali sarang dan meletakkan telurnya."
            },
            {
                "id": "q_01_07",
                "pertanyaan": "Dalam jaring-jaring makanan laut, organisme manakah yang bertindak sebagai produsen primer fotosintetik?",
                "pilihan": ["Ikan Hiu", "Fitoplankton dan Padang Lamun", "Ubur-ubur", "Kepiting Bakau"],
                "jawaban_benar": 1,
                "penjelasan": "Fitoplankton mikroskopis dan tumbuhan lamun memanfaatkan sinar matahari untuk fotosintesis, memproduksi biomassa yang menjadi dasar rantai makanan laut."
            },
            {
                "id": "q_01_08",
                "pertanyaan": "Mengapa air laut terasa asin dan memiliki massa jenis lebih tinggi daripada air tawar?",
                "pilihan": [
                    "Karena mengandung senyawa mineral garam terlarut, terutama Natrium Klorida (NaCl)",
                    "Karena adanya terumbu karang di dasar laut",
                    "Karena air laut tercampur pasir pantai",
                    "Karena suhu air laut sangat dingin"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Salinitas air laut disebabkan oleh konsentrasi garam-garam terlarut yang terbawa dari daratan selama jutaan tahun, didominasi ion Natrium dan Klorida."
            },
            {
                "id": "q_01_09",
                "pertanyaan": "Manakah kelompok biota laut di bawah ini yang tergolong hewan tanpa tulang belakang (invertebrata)?",
                "pilihan": ["Lumba-lumba dan Duyung", "Kima Raksasa dan Terumbu Karang", "Hiu Paus dan Pari Manta", "Penyu Sisik dan Ular Laut"],
                "jawaban_benar": 1,
                "penjelasan": "Kima raksasa (filum Moluska) dan karang (filum Cnidaria) adalah hewan invertebrata yang tidak memiliki kolom tulang belakang (vertebrae)."
            },
            {
                "id": "q_01_10",
                "pertanyaan": "Di zona laut manakah ekosistem terumbu karang dan padang lamun umumnya berkembang paling subur?",
                "pilihan": [
                    "Zona Fotik (laut dangkal yang masih tembus sinar matahari)",
                    "Zona Palung Abisal (dasar laut tanpa cahaya)",
                    "Zona Batial yang gelap gulita",
                    "Zona Kutub es abadi"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Zona fotik (kedalaman 0-50 meter) memungkinkan cahaya matahari menembus air, mendukung proses fotosintesis alga zooxanthellae pada karang dan tumbuhan lamun."
            }
        ]
    },
    {
        "id": "quiz_lvl_02",
        "level": 2,
        "judul": "Level 2: Penjelajah Laut",
        "badge_title": "Penjelajah Laut",
        "deskripsi": "Mengenal biologi mendalam, kebiasaan hidup, dan ancaman pelestarian Duyung (Dugong) di perairan Bintan.",
        "soal": [
            {
                "id": "q_02_01",
                "pertanyaan": "Duyung (Dugong dugon) secara ilmiah diklasifikasikan ke dalam ordo mamalia apa?",
                "pilihan": ["Cetacea", "Sirenia", "Carnivora", "Pinnipedia"],
                "jawaban_benar": 1,
                "penjelasan": "Duyung merupakan anggota ordo Sirenia, satu-satunya kelompok mamalia pemakan tumbuhan (herbivora) yang seluruh siklus hidupnya berlangsung di laut."
            },
            {
                "id": "q_02_02",
                "pertanyaan": "Apa makanan eksklusif seekor duyung dewasa di alam liar?",
                "pilihan": ["Ikan teri dan udang", "Lamun (sea grass)", "Ubur-ubur api", "Plankton mikro"],
                "jawaban_benar": 1,
                "penjelasan": "Duyung adalah herbivora spesialis pemakan lamun. Mereka memakan daun dan rimpang bawah tanah tumbuhan lamun yang kaya akan karbohidrat."
            },
            {
                "id": "q_02_03",
                "pertanyaan": "Berapa perkiraan jumlah biomassa lamun segar yang dikonsumsi seekor duyung dewasa per hari?",
                "pilihan": ["1 hingga 2 kg", "5 hingga 10 kg", "25 hingga 40 kg", "100 hingga 150 kg"],
                "jawaban_benar": 2,
                "penjelasan": "Untuk mencukupi kebutuhan nutrisinya, seekor duyung dewasa dapat menghabiskan 25-40 kg lamun basah setiap hari."
            },
            {
                "id": "q_02_04",
                "pertanyaan": "Berapa lama masa kehamilan (gestasi) induk duyung sebelum melahirkan seekor anak?",
                "pilihan": ["3 sampai 5 bulan", "7 sampai 9 bulan", "13 sampai 15 bulan", "20 sampai 24 bulan"],
                "jawaban_benar": 2,
                "penjelasan": "Induk duyung mengandung selama 13 hingga 15 bulan dan menyusui anaknya hingga berumur 1,5 sampai 2 tahun."
            },
            {
                "id": "q_02_05",
                "pertanyaan": "Mengapa laju regenerasi populasi duyung sangat lambat dibandingkan hewan lain?",
                "pilihan": [
                    "Hanya melahirkan satu anak setiap 3 hingga 7 tahun sekali dan baru dewasa pada usia 10-15 tahun",
                    "Duyung tidak kawin di alam liar",
                    "Telur duyung sering dimakan burung",
                    "Duyung hanya hidup selama 5 tahun"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Reproduksi duyung sangat lambat: kematangan seksual baru tercapai umur 10-15 tahun, dan interval melahirkan anak berkisar 3-7 tahun."
            },
            {
                "id": "q_02_06",
                "pertanyaan": "Kawasan pesisir Pulau Bintan bagian manakah yang dikenal sebagai habitat penting padang lamun duyung?",
                "pilihan": [
                    "Pesisir timur Bintan (Pantai Trikora, Teluk Bakau, Malang Rapat) dan Teluk Sebong",
                    "Tengah hutan daratan Bintan",
                    "Gunung Bintan",
                    "Hanya di kolam air tawar"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Pesisir timur Bintan dan perairan Teluk Sebong memiliki hamparan padang lamun dangkal yang subur, menjadi habitat jelajah alami duyung di Kepri."
            },
            {
                "id": "q_02_07",
                "pertanyaan": "Apa faktor penyebab utama kematian duyung di perairan pesisir akibat aktivitas manusia?",
                "pilihan": [
                    "Tersangkut jaring insang/kelong nelayan (tenggelam lemas) dan tertabrak kapal cepat",
                    "Tersengat ubur-ubur",
                    "Kedinginan saat musim hujan",
                    "Kekurangan air tawar"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Sebagai mamalia bernapas paru-paru, duyung yang terlilit jaring insang tidak dapat naik bernapas dan tewas lemas dalam 15-20 menit."
            },
            {
                "id": "q_02_08",
                "pertanyaan": "Berapa lama rata-rata duyung menyelam sebelum harus muncul ke permukaan air untuk bernapas?",
                "pilihan": ["Setiap 1 menit", "Sekitar 3 hingga 6 menit", "Hingga 5 jam", "Sepanjang hari di bawah air"],
                "jawaban_benar": 1,
                "penjelasan": "Saat beraktivitas normal mencari makan, duyung akan muncul ke permukaan air setiap 3-6 menit sekali untuk mengambil napas melalui kedua lubang hidungnya."
            },
            {
                "id": "q_02_09",
                "pertanyaan": "Kisah mitologi maritim apakah yang konon terinspirasi dari penampakan duyung yang sedang menggendong anaknya?",
                "pilihan": ["Kraken raksasa", "Putri Duyung (Mermaid)", "Monster Loch Ness", "Naga Laut"],
                "jawaban_benar": 1,
                "penjelasan": "Pelaut zaman kuno sering mengasosiasikan duyung yang mengapung di permukaan sambil menyusui anaknya sebagai sosok wanita laut atau putri duyung."
            },
            {
                "id": "q_02_10",
                "pertanyaan": "Apa status konservasi global Duyung menurut IUCN Red List of Threatened Species?",
                "pilihan": ["Least Concern (LC)", "Vulnerable (VU / Rentan)", "Extinct (EX / Punah)", "Domesticated"],
                "jawaban_benar": 1,
                "penjelasan": "Duyung dikategorikan sebagai Vulnerable (VU) oleh IUCN secara global, dengan populasi di beberapa wilayah pesisir berada dalam status Kritis."
            }
        ]
    },
    {
        "id": "quiz_lvl_03",
        "level": 3,
        "judul": "Level 3: Sahabat Ekosistem",
        "badge_title": "Sahabat Ekosistem",
        "deskripsi": "Memahami fungsi vital padang lamun, hutan mangrove pesisir, dan cadangan Blue Carbon di Kepulauan Riau.",
        "soal": [
            {
                "id": "q_03_01",
                "pertanyaan": "Apa istilah internasional untuk cadangan karbon organik yang diserap dan dikunci oleh ekosistem laut dan pesisir?",
                "pilihan": ["Green Carbon", "Blue Carbon (Karbon Biru)", "Brown Carbon", "Black Carbon"],
                "jawaban_benar": 1,
                "penjelasan": "Blue Carbon merujuk pada karbon dioksida yang diserap dari atmosfer dan disimpan oleh vegetasi pesisir (padang lamun, mangrove, dan rawa payau)."
            },
            {
                "id": "q_03_02",
                "pertanyaan": "Berapa kali lebih cepat padang lamun mampu menyerap karbon per hektar dibandingkan hutan hujan tropis daratan?",
                "pilihan": ["Sama saja", "Hingga 5 kali", "Hingga 35 kali lebih cepat", "Lebih lambat dari hutan darat"],
                "jawaban_benar": 2,
                "penjelasan": "Riset oseanografi membuktikan bahwa padang lamun mampu memerangkap karbon di sedimen hingga 35 kali lebih cepat per satuan luas daripada hutan tropis."
            },
            {
                "id": "q_03_03",
                "pertanyaan": "Spesies lamun berdaun panjang dan berakar rimpang kuat manakah yang paling mendominasi pesisir Bintan?",
                "pilihan": ["Enhalus acoroides", "Rosa damascena", "Eichhornia crassipes", "Nelumbo nucifera"],
                "jawaban_benar": 0,
                "penjelasan": "Enhalus acoroides (lamun tropis raksasa) memiliki daun pita lebar hingga 1 meter dan rimpang kokoh yang menjangkar kuat di pasir berlumpur Bintan."
            },
            {
                "id": "q_03_04",
                "pertanyaan": "Mengapa padang lamun dan mangrove memiliki fungsi ekologis sebagai 'nursery ground'?",
                "pilihan": [
                    "Menjadi tempat berteduh, memijah, dan pembesaran anak ikan serta udang dari predator",
                    "Sebagai tempat pembuangan sampah alami",
                    "Tempat kapal berlabuh jangkar",
                    "Tempat perlombaan renang antar-ikan"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Rimbunnya daun lamun dan jalinan akar mangrove menyediakan tempat berlindung serta pakan melimpah bagi larva dan benih biota laut muda."
            },
            {
                "id": "q_03_05",
                "pertanyaan": "Apa jenis tipe perakaran yang khas pada pohon bakau genus Rhizophora di pesisir Bintan?",
                "pilihan": ["Akar serabut tipis", "Akar tunjang bercabang kokoh (stilt roots)", "Akar hisap parasit", "Akar gantung di udara"],
                "jawaban_benar": 1,
                "penjelasan": "Rhizophora memiliki akar tunjang kokoh yang mencuat dari batang pohon ke dalam lumpur untuk menopang pohon di tanah labil pesisir."
            },
            {
                "id": "q_03_06",
                "pertanyaan": "Pohon api-api (Avicennia) memiliki akar vertikal yang mencuat ke atas permukaan lumpur saat surut. Disebut apa akar ini?",
                "pilihan": ["Akar napas (pneumatofor)", "Akar papan", "Akar pelekat", "Akar serabut"],
                "jawaban_benar": 0,
                "penjelasan": "Pneumatofor (akar napas) memiliki jaringan lentisel khusus untuk menyerap oksigen langsung dari udara pada substrat lumpur payau anaerob."
            },
            {
                "id": "q_03_07",
                "pertanyaan": "Sungai di Pulau Bintan bagian utara manakah yang terkenal dengan hutan bakau asri dan ekowisata mangrove?",
                "pilihan": ["Sungai Sebung", "Sungai Musi", "Sungai Mahakam", "Sungai Kapuas"],
                "jawaban_benar": 0,
                "penjelasan": "Sungai Sebung di Teluk Sebong merupakan habitat mangrove terkemuka di Bintan yang terkenal dengan jalur ekowisata susur sungai Bintan Mangrove."
            },
            {
                "id": "q_03_08",
                "pertanyaan": "Bagaimana vegetasi mangrove membantu menjaga kelangsungan hidup terumbu karang di perairan lepas pantai?",
                "pilihan": [
                    "Menjebak dan mengendapkan sedimen lumpur dari daratan agar tidak mengeruhkan air karang",
                    "Menaikkan suhu air laut menjadi panas",
                    "Menurunkan kadar garam laut secara drastis",
                    "Mengusir semua ikan predator karang"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Jalinan akar mangrove menyaring lumpur dan partikel erosi tanah darat, mencegah sedimentasi yang dapat menutupi dan mematikan polip karang."
            },
            {
                "id": "q_03_09",
                "pertanyaan": "Berapa persentase energi gelombang badai atau tsunami yang dapat diredam oleh hutan mangrove lebat ketebalan 100 meter?",
                "pilihan": ["Kurang dari 5%", "Sekitar 10%", "Hingga 66%", "Tidak mampu meredam gelombang"],
                "jawaban_benar": 2,
                "penjelasan": "Kajian kebencanaan menunjukkan hutan mangrove setebal 100 meter dengan kerapatan baik mampu memecah dan meredam energi gelombang pasang hingga 66%."
            },
            {
                "id": "q_03_10",
                "pertanyaan": "Hewan krustasea bernilai ekonomi tinggi apakah yang hidup menggali liang di sela perakaran mangrove Bintan?",
                "pilihan": ["Kepiting Bakau (Scylla serrata)", "Bintang Laut Biru", "Teripang Emas", "Kuda Laut"],
                "jawaban_benar": 0,
                "penjelasan": "Kepiting bakau (Scylla serrata) hidup subur di sela akar mangrove lumpur Bintan dan menjadi komoditas perikanan unggulan masyarakat pesisir."
            }
        ]
    },
    {
        "id": "quiz_lvl_04",
        "level": 4,
        "judul": "Level 4: Penjaga Terumbu Karang",
        "badge_title": "Penjaga Terumbu Karang",
        "deskripsi": "Menyelami keanekaragaman terumbu karang, karang biru, simbiosis alga, dan ancaman pemutihan karang.",
        "soal": [
            {
                "id": "q_04_01",
                "pertanyaan": "Struktur terumbu karang sebenarnya terbentuk dari koloni ribuan hewan kecil bertubuh lunak bernama apa?",
                "pilihan": ["Polip Karang", "Plankton", "Fitoplankton", "Spons Laut"],
                "jawaban_benar": 0,
                "penjelasan": "Karang terbentuk dari koloni hewan mungil bernama polip karang (filum Cnidaria) yang hidup menetap dan membentuk kerangka kalsium."
            },
            {
                "id": "q_04_02",
                "pertanyaan": "Senyawa mineral apakah yang disekresikan oleh polip karang keras untuk membangun fondasi terumbu karang?",
                "pilihan": ["Kalsium Karbonat (CaCO3)", "Silikon Dioksida", "Besi Oksida", "Natrium Hidroksida"],
                "jawaban_benar": 0,
                "penjelasan": "Polip karang mengambil ion kalsium dan karbonat dari air laut untuk mengendapkan batu kapur kalsium karbonat sebagai pelindung tubuhnya."
            },
            {
                "id": "q_04_03",
                "pertanyaan": "Alga fotosintetik mikroskopis apakah yang hidup bersimbiosis mutualisme di dalam jaringan tubuh polip karang?",
                "pilihan": ["Zooxanthellae", "Spirogyra", "Chlorella", "Spirulina"],
                "jawaban_benar": 0,
                "penjelasan": "Zooxanthellae menyumbang hingga 90% nutrisi energi bagi karang lewat fotosintesis dan memberi pigmen warna cerah pada terumbu karang."
            },
            {
                "id": "q_04_04",
                "pertanyaan": "Apa faktor pemicu utama terjadinya fenomena pemutihan karang (coral bleaching) massal di dunia?",
                "pilihan": [
                    "Kenaikan suhu air laut berkepanjangan akibat pemanasan global",
                    "Air laut terlalu banyak mengandung garam",
                    "Kurangnya ikan hiu di lautan",
                    "Hujan salju di perairan tropis"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Suhu air laut yang terlalu hangat membuat polip karang stres dan melepaskan alga zooxanthellae, memperlihatkan kerangka putih kapurnya."
            },
            {
                "id": "q_04_05",
                "pertanyaan": "Meskipun menutupi kurang dari 1% dasar samudera, berapa persentase biota laut yang kehidupannya bergantung pada terumbu karang?",
                "pilihan": ["Hanya 2%", "Sekitar 10%", "Sekitar 25%", "Hampir 100%"],
                "jawaban_benar": 2,
                "penjelasan": "Terumbu karang menjadi rumah bagi sedikitnya 25% dari seluruh keanekaragaman spesies hayati laut dunia, menjadikannya 'hutan hujan lautan'."
            },
            {
                "id": "q_04_06",
                "pertanyaan": "Apa nama ilmiah karang langka berlilin biru (Blue Coral) yang kerangka dalamnya berwarna biru pekat alami?",
                "pilihan": ["Heliopora coerulea", "Acropora cervicornis", "Porites lutea", "Montipora foliosa"],
                "jawaban_benar": 0,
                "penjelasan": "Heliopora coerulea (ordo Helioporacea) adalah satu-satunya karang oktokoral pembentuk terumbu yang memiliki kerangka kalsium berwarna biru besi alami."
            },
            {
                "id": "q_04_07",
                "pertanyaan": "Tipe terumbu karang apakah yang umumnya tumbuh melingkari pulau-pulau di Kabupaten Bintan?",
                "pilihan": ["Karang Tepi (Fringing Reef)", "Karang Penghalang (Barrier Reef)", "Atol Cincin", "Karang Guyot"],
                "jawaban_benar": 0,
                "penjelasan": "Sebagian besar terumbu karang di pesisir Pulau Bintan bertipe fringing reef (karang tepi) yang menempel dekat dengan garis pantai pulau."
            },
            {
                "id": "q_04_08",
                "pertanyaan": "Mengapa penggunaan racun potasium sianida untuk menangkap ikan karang sangat merusak lingkungan?",
                "pilihan": [
                    "Membunuh polip karang, zooxanthellae, serta merusak habitat dasar perairan",
                    "Membuat air laut berubah menjadi air tawar",
                    "Menyebabkan ombak badai",
                    "Membuat ikan menjadi terlalu cepat berenang"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Sianida adalah racun seluler mematikan yang tidak hanya melumpuhkan ikan target tetapi juga memutihkan dan membunuh koloni polip karang sekitarnya."
            },
            {
                "id": "q_04_09",
                "pertanyaan": "Rata-rata berapa kecepatan pertumbuhan koloni karang masif (seperti karang otak Porites) per tahunnya?",
                "pilihan": ["Sangat lambat, hanya 1 hingga 2 cm per tahun", "1 meter per bulan", "10 meter per tahun", "Langsung tumbuh dalam 1 minggu"],
                "jawaban_benar": 0,
                "penjelasan": "Karang masif tumbuh sangat lambat, hanya sekitar 0,5 - 2 cm per tahun. Karang sebesar rumah membutuhkan waktu tumbuh ratusan tahun."
            },
            {
                "id": "q_04_10",
                "pertanyaan": "Pulau di perairan timur Bintan manakah yang terkenal dengan keindahan gugusan terumbu karang alami dan titik selamnya?",
                "pilihan": ["Pulau Mapur", "Pulau Jawa", "Pulau Madura", "Pulau Samosir"],
                "jawaban_benar": 0,
                "penjelasan": "Pulau Mapur di timur Bintan memiliki tutupan karang keras yang luas, menjadi salah satu zona inti konservasi laut dan destinasi wisata selam unggulan."
            }
        ]
    },
    {
        "id": "quiz_lvl_05",
        "level": 5,
        "judul": "Level 5: Ahli Konservasi",
        "badge_title": "Ahli Konservasi",
        "deskripsi": "Mendalami spesies penyu laut, siklus hidup tukik, habitat peneluran, dan upaya konservasi di Bintan.",
        "soal": [
            {
                "id": "q_05_01",
                "pertanyaan": "Berapa jumlah total spesies penyu di dunia, dan berapa di antaranya yang dapat ditemukan di perairan Indonesia?",
                "pilihan": [
                    "7 spesies di dunia, 6 di antaranya ada di Indonesia",
                    "20 spesies di dunia, 2 di Indonesia",
                    "5 spesies di dunia, semuanya di Indonesia",
                    "100 spesies di dunia, 50 di Indonesia"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Dunia hanya memiliki 7 spesies penyu laut yang masih hidup, dan 6 di antaranya berenang serta bertelur di wilayah perairan Indonesia."
            },
            {
                "id": "q_05_02",
                "pertanyaan": "Penyu laut manakah yang berstatus Paling Kritis (Critically Endangered/CR) akibat maraknya perburuan cangkang sisik?",
                "pilihan": ["Penyu Sisik (Eretmochelys imbricata)", "Penyu Hijau", "Penyu Tempayan", "Penyu Pipih"],
                "jawaban_benar": 0,
                "penjelasan": "Penyu sisik (Eretmochelys imbricata) menyandang status Kritis (CR) karena selama berabad-abad diburu secara kejam untuk perhiasan cangkang 'tortoiseshell'."
            },
            {
                "id": "q_05_03",
                "pertanyaan": "Apa makanan utama penyu hijau (Chelonia mydas) setelah mencapai tahap dewasa?",
                "pilihan": ["Padang lamun dan alga laut (herbivora)", "Ikan hiu besar", "Bangkai paus", "Burung camar"],
                "jawaban_benar": 0,
                "penjelasan": "Meskipun tukiknya omnivora, penyu hijau dewasa beralih menjadi herbivora sejati yang memakan bilah lamun dan rumput laut di perairan dangkal."
            },
            {
                "id": "q_05_04",
                "pertanyaan": "Mengapa penyu belimbing (Dermochelys coriacea) sangat rentan mati akibat menelan sampah kantong plastik?",
                "pilihan": [
                    "Karena kantong plastik melayang di kolom air mirip dengan ubur-ubur makanan kesukaannya",
                    "Karena plastik memiliki rasa manis",
                    "Karena penyu belimbing tidak bisa melihat",
                    "Karena plastik menempel di cangkang luarnya"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Penyu belimbing adalah pemakan ubur-ubur spesialis. Kantong plastik transparan yang hanyut menyerupai ubur-ubur dan menyebabkan sumbatan usus fatal."
            },
            {
                "id": "q_05_05",
                "pertanyaan": "Faktor alamiah apakah yang menentukan jenis kelamin embrio tukik penyu di dalam sarang pasir pantai?",
                "pilihan": [
                    "Suhu pasir sarang peneluran (Temperature-dependent sex determination)",
                    "Warna cangkang induk",
                    "Kadar garam air laut",
                    "Ketinggian pasang air laut"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Suhu hangat (di atas 29-30°C) menghasilkan mayoritas tukik betina, sedangkan suhu yang lebih sejuk menghasilkan mayoritas tukik jantan."
            },
            {
                "id": "q_05_06",
                "pertanyaan": "Disebut apakah bayi penyu yang baru menetas dari telur di dalam pasir dan bergegas menuju laut lepas?",
                "pilihan": ["Tukik", "Benur", "Larva", "Penyu kerdil"],
                "jawaban_benar": 0,
                "penjelasan": "Anak penyu yang baru menetas disebut tukik. Mereka melakukan perjalanan maraton (frenzy period) berenang menjauh dari predator pantai."
            },
            {
                "id": "q_05_07",
                "pertanyaan": "Apa ciri khas morfologi paruh penyu sisik yang membedakannya dari penyu hijau?",
                "pilihan": [
                    "Paruhnya melengkung tajam dan ramping menyerupai paruh burung elang",
                    "Mulutnya lebar bergigi tajam",
                    "Tidak memiliki paruh keras",
                    "Paruhnya berbentuk bulat tumpul seperti sendok"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Penyu sisik memiliki paruh runcing sempit mirip paruh elang (hawksbill) untuk mencungkil spons laut dan anemon di celah sempit terumbu karang."
            },
            {
                "id": "q_05_08",
                "pertanyaan": "Pantai berpasir di Pulau Bintan bagian timur manakah yang sering menjadi lokasi pendaratan penyu bertelur?",
                "pilihan": ["Pantai Trikora dan pulau-pulau kecil sekitarnya", "Pelabuhan Sri Bintan Pura", "Kawasan Bandara RHF", "Pusat Kota Tanjungpinang"],
                "jawaban_benar": 0,
                "penjelasan": "Hamparan pasir putih Pantai Trikora hingga pulau-pulau terluar Bintan Timur menjadi tempat bertelur alami penyu sisik dan penyu hijau."
            },
            {
                "id": "q_05_09",
                "pertanyaan": "Mengapa pelepasan tukik ke laut bebas paling baik dilakukan pada saat menjelang matahari terbit atau senja hari?",
                "pilihan": [
                    "Menghindari sengatan panas pasir terik dan meminimalkan ancaman predator visual seperti burung pemangsa",
                    "Agar air laut lebih asin",
                    "Karena tukik takut pada air laut di siang hari",
                    "Supaya tukik dapat tidur di atas air"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Waktu pagi buta atau senja memberikan perlindungan suhu optimum dan menurunkan risiko tukik disambar elang laut, kepiting pantai, atau ikan karang predator."
            },
            {
                "id": "q_05_10",
                "pertanyaan": "Kelompok masyarakat pengawas berbasis komunitas yang dibentuk di desa-desa pesisir untuk mengawasi satwa laut disebut apa?",
                "pilihan": ["Pokmaswas (Kelompok Masyarakat Pengawas)", "Karang Taruna Olahraga", "Koperasi Simpan Pinjam", "Satuan Ronda Malam"],
                "jawaban_benar": 0,
                "penjelasan": "Pokmaswas adalah kelompok sukarelawan masyarakat pesisir yang bermitra resmi dengan KKP dan DKP untuk patroli dan pengawasan biota laut dilindungi."
            }
        ]
    },
    {
        "id": "quiz_lvl_06",
        "level": 6,
        "judul": "Level 6: Pelindung Biota Laut",
        "badge_title": "Pelindung Biota Laut",
        "deskripsi": "Memahami megafauna ikan bertulang rawan, Hiu Paus, Pari Manta Karang, dan biologi unik Kuda Laut.",
        "soal": [
            {
                "id": "q_06_01",
                "pertanyaan": "Apa nama spesies ikan terbesar di muka bumi yang kerap melintasi perairan Indonesia?",
                "pilihan": ["Hiu Paus (Rhincodon typus)", "Ikan Paus Biru", "Ikan Mas Raksasa", "Ikan Arapaima"],
                "jawaban_benar": 0,
                "penjelasan": "Hiu Paus (Rhincodon typus) adalah ikan terbesar di dunia (panjang hingga 18 meter). Ingat, paus biru adalah mamalia, bukan ikan."
            },
            {
                "id": "q_06_02",
                "pertanyaan": "Meskipun memiliki tubuh raksasa seberat puluhan ton, apa makanan utama Hiu Paus di samudera?",
                "pilihan": [
                    "Organisme kecil penyaring: plankton mikro, krill, telur ikan, dan teri kecil",
                    "Mamalia laut seperti anjing laut",
                    "Tumbuhan kelapa laut",
                    "Daging penyu dewasa"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Hiu paus adalah filter-feeder ramah yang menyaring ribuan liter air laut per jam untuk memakan zooplankton mikro dan gerombolan ikan teri kecil."
            },
            {
                "id": "q_06_03",
                "pertanyaan": "Apa fungsi sepasang lobus kepala (cephalic fins) yang menyerupai tanduk pada Pari Manta Karang (Mobula alfredi)?",
                "pilihan": [
                    "Menyalurkan dan mengarahkan aliran air berisi plankton langsung ke dalam rongga mulutnya",
                    "Sebagai senjata menusuk musuh",
                    "Untuk mencium bau karang",
                    "Untuk berpegangan pada dasar pasir"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Lobus sefalik di depan kepala pari manta dapat membuka melebar untuk mengarahkan aliran plankton ke mulutnya atau menggulung saat berenang cepat."
            },
            {
                "id": "q_06_04",
                "pertanyaan": "Mengapa pari manta karang kerap menjadi sasaran perburuan liar ilegal di pasar gelap internasional?",
                "pilihan": [
                    "Diambil pelat insangnya (gill plates) untuk bahan obat tradisional tanpa dasar ilmiah",
                    "Diambil kulitnya untuk sepatu",
                    "Dagingnya beracun",
                    "Diambil taringnya"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Pelat insang manta diperdagangkan secara ilegal ke luar negeri karena mitos pengobatan tradisional yang tidak terbukti secara medis."
            },
            {
                "id": "q_06_05",
                "pertanyaan": "Keunikan sistem reproduksi apakah yang sangat langka di dunia satwa pada Kuda Laut (genus Hippocampus)?",
                "pilihan": [
                    "Kuda laut jantan yang mengandung telur di kantung pengeramnya hingga melahirkan",
                    "Kuda laut bertelur di atas pohon mangrove",
                    "Kuda laut tidak membutuhkan perkawinan",
                    "Anak kuda laut menetas di dalam cangkang kerang"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Kuda laut jantan memiliki kantung pengeram (brood pouch). Betina memindahkan telur ke kantung jantan, dan pejantan membuahi serta mengandung hingga melahirkan."
            },
            {
                "id": "q_06_06",
                "pertanyaan": "Mengapa kuda laut sangat bergantung pada habitat padang lamun dan terumbu karang yang sehat?",
                "pilihan": [
                    "Kuda laut adalah perenang lambat yang menggunakan ekor prehensilnya untuk berpegangan pada batang lamun/karang",
                    "Kuda laut memakan karang keras",
                    "Kuda laut harus bersembunyi dari air laut",
                    "Kuda laut bernapas di udara terbuka"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Dengan sirip punggung kecil, kuda laut tidak mampu melawan arus deras sehingga mengandalkan ekor melingkarnya untuk bertambat pada ranting karang atau lamun."
            },
            {
                "id": "q_06_07",
                "pertanyaan": "Regulasi Menteri Kelautan dan Perikanan Republik Indonesia manakah yang menetapkan status perlindungan penuh bagi Hiu Paus?",
                "pilihan": [
                    "Kepmen KP No. 18/KEPMEN-KP/2013",
                    "Surat Edaran RT setempat",
                    "UU Lalu Lintas Jalan",
                    "Peraturan Pajak Daerah"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Kepmen KP No. 18 Tahun 2013 menetapkan Hiu Paus sebagai biota laut yang dilindungi penuh pada seluruh fase siklus hidup dan bagian tubuhnya di Indonesia."
            },
            {
                "id": "q_06_08",
                "pertanyaan": "Mengapa Hiu Paus dan Pari Manta disebut sebagai 'umbrella species' (spesies payung) dalam konservasi laut?",
                "pilihan": [
                    "Karena upaya perlindungan terhadap mereka secara otomatis melestarikan seluruh ekosistem dan ribuan spesies ikan di sekitarnya",
                    "Karena bentuk tubuhnya mirip payung hujan",
                    "Karena mereka memayungi ikan kecil dari sinar matahari",
                    "Karena mereka hidup di bawah payung laut"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Sebagai spesies berdaya jelajah luas, menjaga jalur migrasi dan kualitas perairan hiu paus/manta otomatis menyelamatkan ribuan spesies penyusun habitat tersebut."
            },
            {
                "id": "q_06_09",
                "pertanyaan": "Bagaimana para peneliti dan saintis kelautan mengidentifikasi individu Hiu Paus secara akurat di alam liar?",
                "pilihan": [
                    "Menganalisis pola bintik dan garis putih di area sisi tubuh belakang insang yang unik mirip sidik jari",
                    "Mengukur panjang ekornya dengan pita",
                    "Melihat warna matanya",
                    "Mendengarkan suara aumannya"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Pola tutul putih di atas permukaan kulit samping hiu paus bersifat unik permanen seumur hidup, dapat diidentifikasi menggunakan algoritma foto sidik bintang."
            },
            {
                "id": "q_06_10",
                "pertanyaan": "Berapa kecepatan renang rata-rata Hiu Paus saat sedang menyaring makanannya di permukaan air laut?",
                "pilihan": ["Sangat santai, sekitar 3 hingga 5 km/jam", "100 km/jam seperti cheetah", "Lebih cepat dari jet supersonik", "Tidak bergerak sama sekali"],
                "jawaban_benar": 0,
                "penjelasan": "Hiu paus berenang dengan gaya mengayun lambat dan santai, umumnya berkecepatan 3-5 km/jam, memudahkan kegiatan pengamatan wisata bahari yang bertanggung jawab."
            }
        ]
    },
    {
        "id": "quiz_lvl_07",
        "level": 7,
        "judul": "Level 7: Penjaga Samudra",
        "badge_title": "Penjaga Samudra",
        "deskripsi": "Eksplorasi moluska kima raksasa, ketam kelapa, dan keunikan biologis fosil hidup Belangkas di pesisir Bintan.",
        "soal": [
            {
                "id": "q_07_01",
                "pertanyaan": "Apa nama spesies kerang moluska berkeping dua (bivalvia) terbesar di dunia yang mendiami terumbu karang?",
                "pilihan": ["Kima Raksasa (Tridacna gigas)", "Kerang Dara Kecil", "Tiram Mutiara Kerdil", "Remis Air Payau"],
                "jawaban_benar": 0,
                "penjelasan": "Tridacna gigas dapat mencapai panjang cangkang lebih dari 1,2 meter dan bobot melampaui 200 kg, menjadikannya kerang terbesar di bumi."
            },
            {
                "id": "q_07_02",
                "pertanyaan": "Mengapa Kima Raksasa membutuhkan perairan terumbu karang yang sangat jernih dan tembus sinar matahari?",
                "pilihan": [
                    "Mantel berdagingnya memiliki jutaan alga zooxanthellae yang memerlukan sinar matahari untuk fotosintesis",
                    "Supaya cangkangnya tidak berlumut",
                    "Agar kima bisa berenang bebas",
                    "Kima takut pada kegelapan malam"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Kima raksasa mendapatkan sebagian besar pasokan energinya dari alga zooxanthellae yang dibudidayakan di dalam lipatan mantel berdagingnya."
            },
            {
                "id": "q_07_03",
                "pertanyaan": "Ketam Kelapa / Kepiting Kenari (Birgus latro) memegang rekor biologi dunia sebagai apa?",
                "pilihan": ["Artropoda darat terbesar di dunia", "Serangga air tercepat", "Ikan terkecil di samudera", "Cacing terpanjang di pantai"],
                "jawaban_benar": 0,
                "penjelasan": "Birgus latro (kelomang darat raksasa) adalah artropoda daratan terbesar di dunia dengan rentang kaki mencapai 1 meter dan bobot hingga 4 kg."
            },
            {
                "id": "q_07_04",
                "pertanyaan": "Kemampuan fisik luar biasa apakah yang dimiliki oleh sepasang capit Ketam Kelapa dewasa?",
                "pilihan": [
                    "Mampu menghasilkan kekuatan remasan ribuan Newton hingga mampu mengupas dan memecah buah kelapa tua",
                    "Dapat menyemprotkan api",
                    "Dapat terbang di udara",
                    "Mampu menyerap listrik petir"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Kekuatan jepit capit ketam kelapa dapat melebihi 3.000 Newton (sebanding gigitan singa), digunakan untuk mengoyak sabut dan batok kelapa."
            },
            {
                "id": "q_07_05",
                "pertanyaan": "Belangkas (Tachypleus gigas) kerap dijuluki sebagai 'fosil hidup' oleh para biolog karena alasan apa?",
                "pilihan": [
                    "Bentuk anatomi tubuhnya tidak mengalami perubahan signifikan sejak lebih dari 400 juta tahun lalu",
                    "Belangkas terbuat dari batu kapur",
                    "Belangkas tidak bisa mati",
                    "Belangkas hanya hidup di dalam fosil museum"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Fosil belangkas dari zaman Ordovisium (445 juta tahun lalu) menunjukkan morfologi yang hampir identik dengan belangkas yang hidup di pesisir Bintan saat ini."
            },
            {
                "id": "q_07_06",
                "pertanyaan": "Apa keunikan darah Belangkas yang menjadikannya sangat bernilai mahal dalam industri medis dan farmasi global?",
                "pilihan": [
                    "Darahnya berwarna biru (hemosianin) dan mengandung senyawa LAL untuk menguji kontaminasi racun endotoksin bakteri",
                    "Darahnya mengandung serbuk emas murni",
                    "Darahnya dapat digunakan sebagai bahan bakar bensin",
                    "Darahnya berasa manis seperti sirup"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Darah belangkas mengandung tembaga (hemosianin biru) dan amebosit yang membeku seketika saat kontak dengan racun bakteri, esensial untuk uji vaksin/obat steril."
            },
            {
                "id": "q_07_07",
                "pertanyaan": "Di manakah habitat pantai tempat Belangkas bertelur dan mencari makan kerang kecil di Pulau Bintan?",
                "pilihan": [
                    "Lumpur berpasir di kawasan estuari muara sungai dan pantai mangrove saat pasang tertinggi",
                    "Puncak bukit daratan",
                    "Kolam semen buatan",
                    "Di dalam gua bawah tanah"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Belangkas bermigrasi dari laut dangkal menuju pantai pasir berlumpur estuari untuk bertelur saat malam purnama atau pasang perbani."
            },
            {
                "id": "q_07_08",
                "pertanyaan": "Apa ancaman terbesar yang menyebabkan kima raksasa di perairan Kepulauan Riau semakin langka?",
                "pilihan": [
                    "Perburuan liar untuk diambil dagingnya dan cangkang kapurnya sebagai bahan kerajinan ukir bernilai mahal",
                    "Mati kedinginan saat musim hujan",
                    "Dimangsa burung elang",
                    "Kelebihan jumlah makanan di karang"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Eksploitasi cangkang kima raksasa untuk bahan ukiran lantai dan perhiasan mewah telah mengikis habis stok kima dewasa di alam liar."
            },
            {
                "id": "q_07_09",
                "pertanyaan": "Berapa lama estimasi usia hidup alami yang dapat dicapai oleh seekor Ketam Kelapa jika habitatnya terjaga?",
                "pilihan": ["Dapat mencapai 40 hingga 60 tahun", "Hanya 6 bulan", "Maksimal 2 tahun", "1.000 tahun"],
                "jawaban_benar": 0,
                "penjelasan": "Ketam kelapa tumbuh sangat lambat dan dapat hidup hingga usia 50-60 tahun, menjadikannya sangat rapuh jika diburu berlebihan."
            },
            {
                "id": "q_07_10",
                "pertanyaan": "Secara taksonomi filogenetik, belangkas sebenarnya berkerabat lebih dekat dengan kelompok hewan apa daripada kepiting sejati?",
                "pilihan": [
                    "Subfilum Chelicerata (lebih dekat ke laba-laba dan kalajengking)",
                    "Kelompok cumi-cumi dan gurita",
                    "Ikan hiu bertulang rawan",
                    "Mamalia berbulu"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Meskipun disebut 'horseshoe crab', belangkas bukan krustasea kepiting melainkan anggota Chelicerata, kerabat dekat laba-laba purba (ordo Xiphosura)."
            }
        ]
    },
    {
        "id": "quiz_lvl_08",
        "level": 8,
        "judul": "Level 8: Pakar Ekosistem",
        "badge_title": "Pakar Ekosistem",
        "deskripsi": "Menguasai tingkat trofik makanan laut, bioindikator lingkungan, fenomena pemutihan, dan dinamika estuari.",
        "soal": [
            {
                "id": "q_08_01",
                "pertanyaan": "Apa yang dimaksud dengan konsep 'tingkat trofik' (trophic level) dalam ekologi kelautan?",
                "pilihan": [
                    "Posisi hierarkis suatu organisme dalam jalur aliran energi dan rantai makanan ekosistem",
                    "Kecepatan berenang ikan saat pasang",
                    "Kedalaman laut tempat ikan tidur",
                    "Suhu air laut rata-rata bulanan"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Tingkat trofik mengukur kedudukan organisme dalam transfer energi: Trofik 1 (produsen), Trofik 2 (herbivora), hingga Trofik 4/5 (predator puncak)."
            },
            {
                "id": "q_08_02",
                "pertanyaan": "Organisme manakah yang bertindak sebagai pembersih alami parasit dan jaringan mati pada ikan karang di stasiun pembersihan?",
                "pilihan": [
                    "Ikan dokter (Labroides dimidiatus) dan udang pembersih (Lysmata)",
                    "Ubur-ubur kotak beracun",
                    "Hiu macan karnivora",
                    "Bintang laut mahkota duri"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Ikan dokter dan udang pembersih menjalin simbiosis mutualisme: memakan parasit dari mulut dan sisik ikan besar tanpa dimangsa."
            },
            {
                "id": "q_08_03",
                "pertanyaan": "Apa dampak negatif 'trophic cascade' jika hiu sebagai predator puncak dihabisi secara berlebihan?",
                "pilihan": [
                    "Predator menengah melonjak pesat, memangsa habis ikan herbivora pembersih alga, hingga terumbu karang mati tertutup lumut",
                    "Semua ikan laut otomatis menjadi herbivora",
                    "Air laut berubah menjadi jernih total",
                    "Terumbu karang tumbuh 10 kali lebih cepat"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Hilangnya predator puncak memicu ledakan predator menengah yang menghabisi ikan kakatua/herbivora, memicu 'algal overgrowth' yang mematikan karang."
            },
            {
                "id": "q_08_04",
                "pertanyaan": "Apa peran ekologis makroalga genus Sargassum yang mengapung di perairan laut lepas Kepulauan Riau?",
                "pilihan": [
                    "Menjadi habitat pelagis terapung tempat berlindung dan mencari makan bagi tukik penyu dan benih ikan",
                    "Menyebabkan air laut menjadi beracun",
                    "Menghancurkan kapal nelayan",
                    "Membunuh semua jenis terumbu karang"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Rumpun makroalga Sargassum membentuk ekosistem pelagis terapung yang sangat kaya nutrisi bagi benih ikan layang, kembung, dan anak penyu."
            },
            {
                "id": "q_08_05",
                "pertanyaan": "Mengapa komunitas terumbu karang dan lamun sering digunakan para ilmuwan sebagai 'bioindikator' mutu lingkungan?",
                "pilihan": [
                    "Karena respon fisiologisnya sangat peka terhadap perubahan suhu, sedimentasi, dan pencemaran kimia air laut",
                    "Karena harganya sangat murah",
                    "Karena karang dapat berbicara",
                    "Karena mereka hanya hidup di air yang tercemar limbah"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Sensitivitas tinggi polip karang dan lamun terhadap polusi menjadikan kesehatan mereka cermin langsung dari kualitas ekosistem perairan sekitarnya."
            },
            {
                "id": "q_08_06",
                "pertanyaan": "Apa dampak bahaya fenomena 'eutrofikasi' (pengkayaan nutrien fosfat/nitrogen berlebih dari pupuk/limbah) di perairan pesisir?",
                "pilihan": [
                    "Memicu mekar alga beracun (algal bloom) yang menyerap habis oksigen terlarut saat membusuk hingga memicu kematian massal ikan",
                    "Membuat ikan tumbuh sebesar perahu",
                    "Mendinginkan suhu bumi secara mendadak",
                    "Membuat air laut berubah menjadi air tawar bening"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Eutrofikasi memicu hipoksia (kondisi mati oksigen) saat jutaan alga mati diuraikan bakteri, menciptakan 'zona mati' tanpa kehidupan bagi biota laut."
            },
            {
                "id": "q_08_07",
                "pertanyaan": "Disebut apakah zona transisi alami bertahap antara dua ekosistem yang berbeda (seperti antara hutan bakau dan padang lamun)?",
                "pilihan": ["Ekoton (Ecotone)", "Episentrum", "Klimaks", "Biosfer"],
                "jawaban_benar": 0,
                "penjelasan": "Ekoton adalah zona perbatasan antarekosistem yang memiliki keanekaragaman spesies sangat tinggi karena menampung biota dari kedua komunitas berdampingan."
            },
            {
                "id": "q_08_08",
                "pertanyaan": "Apa peran ekologis hewan spons laut (Porifera) dalam menjaga keseimbangan terumbu karang Bintan?",
                "pilihan": [
                    "Menyaring ribuan liter air laut per hari dan mendaur ulang karbon organik terlarut bagi fauna bentik",
                    "Memakan cangkang penyu",
                    "Membuat air laut berbusa deterjen",
                    "Menyerap seluruh garam laut"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Spons laut bertindak sebagai filter biologis ulung yang membersihkan partikel bakteri dan mengubah karbon terlarut menjadi biomassa detritus bagi invertebrata lain."
            },
            {
                "id": "q_08_09",
                "pertanyaan": "Bagaimana ledakan populasi alga berlebih (overgrowth) dapat membunuh koloni karang keras?",
                "pilihan": [
                    "Menutupi permukaan karang, menghalangi cahaya matahari untuk zooxanthellae, dan meracuni jaringan polip",
                    "Menggigit kerangka kapur karang",
                    "Mengangkat karang ke daratan",
                    "Menyerap seluruh kalsium air laut"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Alga yang tidak terkendali akan bersaing memperebutkan ruang, menyelimuti polip karang hingga mati lemas tanpa cahaya matahari untuk fotosintesis."
            },
            {
                "id": "q_08_10",
                "pertanyaan": "Faktor fisik oseanografi apakah yang berfluktuasi paling tajam setiap beberapa jam di muara sungai dan estuari Bintan?",
                "pilihan": [
                    "Tingkat salinitas air akibat percampuran air tawar sungai dan pasang surut air laut",
                    "Gaya gravitasi bumi",
                    "Kecepatan rotasi bumi",
                    "Kandungan belerang gunung api"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Salinitas muara bergeser drastis dari tawar (0 ppt), payau (15 ppt), hingga asin laut (32 ppt) mengikuti ritme pasang surut harian bulan dan matahari."
            }
        ]
    },
    {
        "id": "quiz_lvl_09",
        "level": 9,
        "judul": "Level 9: Master Konservasi",
        "badge_title": "Master Konservasi",
        "deskripsi": "Penerapan kode etik interaksi satwa laut, pertolongan pertama satwa terdampar, dan mitigasi bycatch nelayan.",
        "soal": [
            {
                "id": "q_09_01",
                "pertanyaan": "Berapa jarak aman minimal yang harus dijaga wisatawan saat berjumpa megafauna laut (penyu, duyung, hiu paus) di alam bebas?",
                "pilihan": ["Minimal 3 hingga 5 meter", "0 cm (wajib disentuh)", "1 kilometer", "50 meter"],
                "jawaban_benar": 0,
                "penjelasan": "Jarak aman 3-5 meter mencegah satwa merasa terancam, menghindari risiko tersengat/tertabrak sirip, dan mencegah transmisi penyakit zoonosis."
            },
            {
                "id": "q_09_02",
                "pertanyaan": "Mengapa wisatawan dilarang keras memegang, menyentuh, atau menunggangi penyu laut di alam bebas?",
                "pilihan": [
                    "Merusak lapisan lendir pelindung kulit, menularkan bakteri manusia, dan memicu stres henti napas fatal",
                    "Karena penyu dapat menggigit menjadi batu",
                    "Karena cangkang penyu mudah terbakar",
                    "Supaya penyu tidak menjadi jinak"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Sentuhan manusia mentransfer kuman/bakteri asing serta membuat penyu panik hingga mengalami asfiksia (gagal bernapas) di dasar perairan."
            },
            {
                "id": "q_09_03",
                "pertanyaan": "Apa bahaya utama penggunaan lampu kilat (flash/blitz) kamera saat mendokumentasikan satwa laut malam hari?",
                "pilihan": [
                    "Membutakan mata satwa secara temporer sehingga panik menabrak karang tajam atau kapal",
                    "Membuat baterai kamera meledak",
                    "Membakar air laut",
                    "Membuat karang berubah warna"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Cahaya kilat mendadak merusak adaptasi penglihatan satwa laut di kegelapan, memicu disorientasi parah dan kepanikan membentur bebatuan karang."
            },
            {
                "id": "q_09_04",
                "pertanyaan": "Apa tindakan paling FATAL yang pantang dan HARUS DIHINDARI saat menolong lumba-lumba atau duyung terdampar?",
                "pilihan": [
                    "Menutup atau menyiramkan air langsung ke dalam lubang napas (blowhole) di atas kepalanya",
                    "Membasahi punggungnya dengan kain basah",
                    "Menghubungi petugas berwenang",
                    "Melindungi satwa dari terik matahari"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Menyiram air atau menutup blowhole menyebabkan air masuk langsung ke paru-paru mamalia laut, mengakibatkan mereka tersedak dan mati lemas seketika!"
            },
            {
                "id": "q_09_05",
                "pertanyaan": "Bagaimana prosedur yang benar menjaga kelembapan tubuh mamalia laut terdampar di pasir terik sebelum tim evakuasi tiba?",
                "pilihan": [
                    "Menyelimutkan handuk basah di tubuh satwa (tanpa menutupi blowhole) dan menyiram air laut secara berkala",
                    "Menguburnya di dalam pasir kering",
                    "Menjemurnya di atas terpal panas",
                    "Memberinya minum air kelapa manis"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Kain basah dan siraman air laut perlahan menjaga suhu tubuh tetap sejuk dan mencegah dehidrasi parah pada lapisan kulit mamalia laut."
            },
            {
                "id": "q_09_06",
                "pertanyaan": "Mengapa pantang menyeret ekor atau sirip pektoral lumba-lumba/duyung saat menggesernya ke air?",
                "pilihan": [
                    "Dapat mengakibatkan dislokasi sendi, kerusakan saraf tulang belakang, dan patah tulang panggul yang fatal",
                    "Karena ekornya beracun",
                    "Supaya celana penolong tidak kotor",
                    "Karena lumba-lumba tidak suka ditarik"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Kerangka sirip dan tulang ekor mamalia laut sangat sensitif terhadap traksi berat. Gesekan pada pasir dapat merobek persendian tubuhnya."
            },
            {
                "id": "q_09_07",
                "pertanyaan": "Teknologi modifikasi alat tangkap apakah yang terbukti mampu menurunkan bycatch penyu pada jaring insang malam hari hingga 70%?",
                "pilihan": [
                    "Pemasangan lampu LED hijau penolak penyu di tali ris atas jaring (Net Illumination)",
                    "Mengecat jaring dengan warna hitam legam",
                    "Memasang bom suara di bawah jaring",
                    "Menggunakan jaring dari kawat besi tebal"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Lampu LED hijau malam hari tampak jelas oleh spektrum mata penyu sehingga mereka menghindar, namun tidak mengurangi tangkapan ikan target nelayan."
            },
            {
                "id": "q_09_08",
                "pertanyaan": "Berapa sudut kemiringan posisi kepala penyu yang dianjurkan saat prosedur resusitasi akibat kemasukan air di atas perahu nelayan?",
                "pilihan": [
                    "Kepala diposisikan miring ke bawah sekitar 30 derajat untuk mengeluarkan cairan dari saluran pernapasan",
                    "Kepala tegak lurus ke atas 90 derajat",
                    "Penyu dibalik telentang di terik matahari",
                    "Tidak perlu diubah posisinya"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Memiringkan bagian depan tubuh penyu 30 derajat ke bawah memungkinkan gravitasi membantu mengeluarkan air laut yang menyumbat paru-parunya."
            },
            {
                "id": "q_09_09",
                "pertanyaan": "Kandungan senyawa kimia apakah dalam tabir surya biasa yang dilarang karena merusak DNA larva karang dan memicu bleaching?",
                "pilihan": [
                    "Oxybenzone dan Octinoxate",
                    "Minyak kelapa sawit",
                    "Vitamin C dan Kalsium",
                    "Air mineral murni"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Oxybenzone dan Octinoxate adalah filter UV kimiawi sintetis yang sangat toksik bagi polip karang dan memicu pemutihan karang pada konsentrasi renik."
            },
            {
                "id": "q_09_10",
                "pertanyaan": "Berapa nomor panggilan darurat nasional terpadu untuk SAR dan kecelakaan laut di wilayah perairan Indonesia?",
                "pilihan": ["115 (Basarnas)", "911", "007", "108"],
                "jawaban_benar": 0,
                "penjelasan": "Nomor darurat 115 adalah saluran siaga 24 jam Badan SAR Nasional (Basarnas) untuk evakuasi cepat kedaruratan di perairan laut Indonesia."
            }
        ]
    },
    {
        "id": "quiz_lvl_10",
        "level": 10,
        "judul": "Level 10: Legenda Penjaga Laut",
        "badge_title": "Legenda Penjaga Laut",
        "deskripsi": "Menguasai payung hukum konservasi, zonasi KKPD Bintan, sanksi pidana kejahatan satwa, dan kebijakan CITES.",
        "soal": [
            {
                "id": "q_10_01",
                "pertanyaan": "Apa undang-undang pokok di Republik Indonesia yang mengatur tentang Konservasi Sumber Daya Alam Hayati dan Ekosistemnya?",
                "pilihan": [
                    "UU No. 5 Tahun 1990 jo. UU No. 32 Tahun 2024",
                    "UU Hak Cipta dan Paten",
                    "UU Perseroan Terbatas",
                    "Kitab Undang-Undang Hukum Dagang"
                ],
                "jawaban_benar": 0,
                "penjelasan": "UU No. 5 Tahun 1990 yang telah diperbarui dengan UU No. 32 Tahun 2024 merupakan payung hukum tertinggi penegakan hukum konservasi hayati di Indonesia."
            },
            {
                "id": "q_10_02",
                "pertanyaan": "Apa ancaman hukuman pidana bagi pelaku yang terbukti menangkap, membunuh, atau memperniagakan biota laut dilindungi menurut undang-undang?",
                "pilihan": [
                    "Pidana penjara maksimal 5 hingga 10 tahun dan denda pidana hingga miliaran rupiah",
                    "Hanya teguran lisan di balai desa",
                    "Membayar ganti rugi Rp 5.000",
                    "Bebas tanpa sanksi apapun"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Pasal 40 UU Konservasi menjatuhkan sanksi kurungan penjara berat serta denda finansial maksimal guna memberi efek jera terhadap kejahatan satwa dilindungi."
            },
            {
                "id": "q_10_03",
                "pertanyaan": "Berdasarkan Peraturan Menteri LHK No. P.106/2018, berapakah jumlah spesies penyu di Indonesia yang berstatus dilindungi penuh?",
                "pilihan": [
                    "Seluruh 6 spesies penyu yang ada di Indonesia dilindungi penuh tanpa pengecualian",
                    "Hanya 1 spesies saja",
                    "Tidak ada yang dilindungi",
                    "Hanya penyu yang berukuran raksasa"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Semua spesies penyu di Indonesia (Penyu Hijau, Sisik, Belimbing, Lekang, Tempayan, dan Pipih) dilindungi penuh oleh Permen LHK P.106/2018."
            },
            {
                "id": "q_10_04",
                "pertanyaan": "Apa kepanjangan resmi dari konvensi internasional CITES yang mengawasi perdagangan flora dan fauna liar dunia?",
                "pilihan": [
                    "Convention on International Trade in Endangered Species of Wild Fauna and Flora",
                    "Center for International Transportation of Ecological Species",
                    "Council for Island Tourism and Environment Safety",
                    "Committee for Investigating Threatened Ecological Systems"
                ],
                "jawaban_benar": 0,
                "penjelasan": "CITES adalah pakta perjanjian antarnegara di bawah naungan PBB untuk memastikan perdagangan komersial internasional tidak mengancam kelangsungan hidup satwa liar."
            },
            {
                "id": "q_10_05",
                "pertanyaan": "Spesies biota laut yang didaftarkan ke dalam kategori 'CITES Appendix I' memiliki status regulasi apa?",
                "pilihan": [
                    "Dilarang keras seluruh bentuk perdagangan internasional untuk tujuan komersial",
                    "Bebas dijualbelikan di supermarket tanpa izin",
                    "Hanya boleh dijual saat hari libur nasional",
                    "Hanya dilindungi di benua Eropa"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Apendiks I mencakup spesies paling terancam punah (seperti penyu laut dan duyung). Seluruh perdagangan spesimen komersial lintas negara dilarang mutlak."
            },
            {
                "id": "q_10_06",
                "pertanyaan": "Dalam sistem zonasi Kawasan Konservasi Perairan Daerah (KKPD) Bintan, zona apakah yang DILARANG KERAS untuk penangkapan ikan maupun tambat jangkar?",
                "pilihan": ["Zona Inti (Core Zone)", "Zona Pemanfaatan Terbatas", "Zona Pelabuhan Niaga", "Zona Pemukiman Warga"],
                "jawaban_benar": 0,
                "penjelasan": "Zona Inti merupakan suaka mutlak yang diperuntukkan murni sebagai tempat perlindungan plasma nutfah, pemijahan alami, dan penelitian ilmiah berizin."
            },
            {
                "id": "q_10_07",
                "pertanyaan": "Apa istilah ilmiah oseanografi untuk fenomena limpahan stok ikan dewasa dari Zona Inti konservasi ke area tangkap nelayan di luarnya?",
                "pilihan": ["Spill-over Effect (Efek Limpahan)", "Tsunami Effect", "El Nino Oscillation", "Upwelling Ekstrem"],
                "jawaban_benar": 0,
                "penjelasan": "Spill-over effect membuktikan bahwa zona inti tanpa tangkap menghasilkan kepadatan ikan tinggi yang melimpah keluar, meningkatkan pendapatan nelayan sekitar."
            },
            {
                "id": "q_10_08",
                "pertanyaan": "Direktorat jenderal dan aparat penegak hukum di bawah KKP yang bertugas berpatroli menindak illegal fishing di laut adalah?",
                "pilihan": ["Ditjen PSDKP (Pengawasan Sumber Daya Kelautan dan Perikanan)", "Kementerian Pendidikan", "Dinas Kebersihan Kota", "Badan Meteorologi BMKG"],
                "jawaban_benar": 0,
                "penjelasan": "PSDKP KKP bersama armada kapal pengawas patroli mengawal kedaulatan laut dari destructive fishing dan eksploitasi satwa laut terlarang di perairan Indonesia."
            },
            {
                "id": "q_10_09",
                "pertanyaan": "Menurut UU Perikanan No. 45/2009, sanksi bagi pelaku penangkapan ikan menggunakan bahan peledak (bom) atau racun kimia adalah?",
                "pilihan": [
                    "Pidana penjara maksimal 6 tahun dan denda hingga Rp 1,2 Miliar",
                    "Membersihkan perahu selama 1 hari",
                    "Hanya menyumbang ikan ke pasar",
                    "Tidak ada sanksi pidana"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Pasal 84 UU No. 45 Tahun 2009 mengancam penangkap ikan dengan bahan kimia/peledak dengan penjara maksimal 6 tahun dan denda paling banyak Rp 1,2 Miliar."
            },
            {
                "id": "q_10_10",
                "pertanyaan": "Inisiatif kemitraan multilateral 6 negara kawasan Pasifik yang dipimpin Indonesia untuk pelestarian segitiga karang dunia disebut?",
                "pilihan": [
                    "Coral Triangle Initiative (CTI-CFF)",
                    "World Trade Organization (WTO)",
                    "OPEC Petroleum Forum",
                    "G20 Finance Track"
                ],
                "jawaban_benar": 0,
                "penjelasan": "Coral Triangle Initiative on Coral Reefs, Fisheries, and Food Security (CTI-CFF) adalah inisiatif pelestarian segitiga karang dunia yang berpusat di Indonesia."
            }
        ]
    }
]

output_path = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "data", "seed_quizzes.json"))

with open(output_path, "w", encoding="utf-8") as f:
    json.dump(levels_data, f, ensure_ascii=False, indent=2)

print(f"Successfully generated {len(levels_data)} levels with total {sum(len(lvl['soal']) for lvl in levels_data)} questions!")
