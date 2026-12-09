/// Bölümlerde rastgele seçilen Türkçe kelimeler (BÜYÜK harf).
/// Yeni kelime eklemek için listeye yazman yeterli (3–7 harf).
const List<String> kelimeHavuzu = [
  // 3 harf
  'ARI', 'KUŞ', 'BAL', 'GÖL', 'GÜL', 'DAĞ', 'YOL', 'SAZ', 'KAR', 'KAŞ',
  'GÖZ', 'DİŞ', 'DİL', 'AYI', 'KAZ', 'BEZ', 'SÜT', 'ÇAY', 'TUZ', 'YAĞ',
  'ŞAL', 'TOP', 'KOL', 'BAŞ', 'YÜZ', 'ADA', 'KUM', 'TAŞ', 'ANA', 'ZİL',
  'TEL', 'SAÇ', 'KEK', 'ÇAM', 'NAR', 'MUZ', 'KÖK', 'DAL', 'CAM', 'KAP',
  'SEL', 'KIŞ', 'YAZ', 'GÜN', 'FİL', 'PUL', 'MUM', 'KÖY', 'BOY', 'TAÇ',
  'ÇAN', 'OYA', 'SOY', 'TÜY', 'BİR', 'İKİ', 'OVA', 'BUZ', 'KİR', 'ŞİŞ',
  'ROL', 'ZAR', 'ÇİT', 'KUL', 'NET', 'TEN', 'HAL', 'ÇÖP', 'SİS', 'TAY',
  // 4 harf
  'ELMA', 'KAPI', 'OKUL', 'KUZU', 'KEDİ', 'AYVA', 'ERİK', 'İNEK', 'KEÇİ', 'MASA',
  'SAAT', 'ÜZÜM', 'YUVA', 'DERE', 'TEPE', 'KALE', 'KUPA', 'BOYA', 'HALI', 'SOBA',
  'ETEK', 'ŞİİR', 'ANNE', 'BABA', 'ABLA', 'DEDE', 'AMCA', 'DAYI', 'HALA', 'GECE',
  'YAZI', 'KUTU', 'AĞAÇ', 'VADİ', 'GEMİ', 'UÇAK', 'TREN', 'OTEL', 'PARK', 'MÜZE',
  'CUMA', 'MAVİ', 'SARI', 'KÜPE', 'KURT', 'DEVE', 'OTUZ', 'ALTI', 'YEDİ', 'ÇİVİ',
  'TAVA', 'KASE', 'NANE', 'LALE', 'ATEŞ', 'HAVA', 'OCAK', 'BACA', 'ÇATI', 'KAYA',
  'KIYI', 'KUYU', 'ÖDEV', 'DERS', 'NOTA', 'TOKA', 'KOVA', 'ÇUVAL', 'DÜĞME',
  'İPEK', 'ŞİŞE', 'ÇÖREK', 'KAYIK', 'YELE', 'TARLA', 'ÇİFT',
  // 5 harf
  'ARMUT', 'ASLAN', 'BALIK', 'LİMON', 'DENİZ', 'KAŞIK', 'ÇATAL', 'TABAK', 'ŞAPKA', 'KAZAK',
  'ÇORAP', 'ÇİZME', 'ROMAN', 'ŞARKI', 'DAVUL', 'ZURNA', 'KEMAN', 'GİTAR', 'BEBEK', 'TEYZE',
  'SABAH', 'AKŞAM', 'BAHAR', 'BULUT', 'GÜNEŞ', 'ÇANTA', 'KİTAP', 'KALEM', 'SİLGİ', 'ÇİÇEK',
  'ORMAN', 'NEHİR', 'ŞEHİR', 'KÖPRÜ', 'SOKAK', 'ARABA', 'PAZAR', 'YEŞİL', 'BEYAZ', 'SİYAH',
  'PEMBE', 'ALTIN', 'GÜMÜŞ', 'DEMİR', 'BAKIR', 'YÜZÜK', 'TAVUK', 'HOROZ', 'ÖRDEK', 'TİLKİ',
  'KOYUN', 'ÇORBA', 'PİLAV', 'EKMEK', 'BÖREK', 'KEBAP', 'SİMİT', 'HELVA', 'LOKUM', 'TURŞU',
  'BİBER', 'SOĞAN', 'HAVUÇ', 'MARUL', 'KAVUN', 'ÇİLEK', 'KİRAZ', 'VİŞNE', 'İNCİR', 'ŞEKER',
  'BAMYA', 'MISIR', 'KUMAŞ', 'DÜDÜK', 'ZEMİN', 'DUVAR', 'PERDE', 'YATAK', 'FIRIN', 'BAHÇE',
  'KAPAK', 'KİLİT', 'SINIF', 'TAHTA', 'SINAV', 'KARNE', 'SEKİZ', 'DOKUZ', 'BÖCEK', 'KAHVE',
  'TARAK', 'PAMUK', 'BEREKET', 'KUZEY', 'GÜNEY', 'DOĞU', 'BATI', 'HAZİNE', 'KARTAL', 'SERÇE',
  // 6 harf
  'GÖMLEK', 'PİYANO', 'YAĞMUR', 'YILDIZ', 'DEFTER', 'YAPRAK', 'ZÜRAFA', 'MAYMUN', 'KAPLAN', 'TAVŞAN',
  'PEYNİR', 'ZEYTİN', 'KAYMAK', 'SALATA', 'KARPUZ', 'TOPRAK', 'KOLTUK', 'YASTIK', 'BARDAK', 'ZAMBAK',
  'SÜMBÜL', 'KAMYON', 'BALKON', 'MUTFAK', 'MEKTUP', 'BAYRAK', 'KUMSAL', 'ŞELALE', 'LAHANA', 'SÖZLÜK',
  'GÖZLÜK', 'MİNARE', 'SİNCAP', 'KORSAN', 'ÇAKMAK', 'TERLİK', 'HAMSİ', 'KÖFTE', 'PASTA',
  'ÇİFTÇİ', 'KUYRUK', 'BULMACA', 'MERMER', 'KİBRİT', 'ÇEKİÇ', 'TORBA', 'KUTUP', 'ŞİMŞEK', 'GÜVERCİN',
  // 7 harf
  'KIRMIZI', 'TURUNCU', 'BAKLAVA', 'PATATES', 'DOMATES', 'PAPATYA', 'MENEKŞE', 'TENCERE', 'ANAHTAR', 'PENCERE',
  'OKYANUS', 'KELEBEK', 'ÖĞRENCİ', 'KAVANOZ', 'HASTANE', 'ISPANAK', 'KARINCA', 'ÖRÜMCEK', 'TELEFON', 'KARAMEL',
  'ÇİKOLATA', 'YUMURTA', 'SALINCAK', 'MAKARNA', 'SÜPÜRGE', 'GÖKYÜZÜ', 'YELKENLİ',
];
