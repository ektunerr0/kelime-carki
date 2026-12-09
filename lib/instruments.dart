import 'instrument_credits.dart';

/// Her 30 bölümlük durağın sonunda kazanılan enstrüman.
class Instrument {
  const Instrument(this.id, this.name, this.family, this.description);
  final String id;
  final String name;
  final String family;
  final String description;

  String get asset => 'assets/instruments/$id.jpg';
  String get credit => instrumentCredits[id] ?? '';
}

const int levelsPerStage = 30;

int stageOf(int level) => (level - 1) ~/ levelsPerStage + 1;

/// Bu durak için ödül enstrümanı (koleksiyon bitince null).
Instrument? instrumentForStage(int stage) =>
    stage >= 1 && stage <= instruments.length ? instruments[stage - 1] : null;

const instruments = <Instrument>[
  Instrument('baglama', 'Bağlama', 'Telli',
      'Türk halk müziğinin en sevilen sazı. Uzun sapı, perdeleri ve mızrapla çalınan telleriyle türkülerin vazgeçilmezi.'),
  Instrument('ud', 'Ud', 'Telli',
      'Perdesiz sapı ve armut biçimli gövdesiyle Türk ve Arap müziğinin köklü sazı. Mızrapla, sıcak ve derin bir sesle çalınır.'),
  Instrument('kanun', 'Kanun', 'Telli',
      'Dizlerin üzerine konan, yamuk gövdeli, onlarca telli bir saz. Mandal denen küçük kollarla perde inceliklerine ayar yapılır.'),
  Instrument('ney', 'Ney', 'Üflemeli',
      'Kamıştan yapılan, yumuşak ve nefesli sesiyle tasavvuf müziğinin sembolü olmuş kadim bir üflemeli çalgı.'),
  Instrument('darbuka', 'Darbuka', 'Vurmalı',
      'Kadeh biçimli gövdesiyle parmaklarla çalınan vurmalı çalgı. "Düm" ve "tek" sesleriyle ritmin kalbidir.'),
  Instrument('klasik_gitar', 'Klasik Gitar', 'Telli',
      'Naylon telli, parmakla çalınan gitar. Klasik müzikten flamenkoya kadar geniş bir dünyanın çalgısıdır.'),
  Instrument('keman', 'Keman', 'Yaylı',
      'Yayla çalınan dört telli çalgı. Orkestranın en parlak seslerinden biri, Türk müziğinde de çok sevilir.'),
  Instrument('piyano', 'Piyano', 'Tuşlu',
      'Tuşlara basınca keçe çekiçlerin tellere vurduğu, 88 tuşlu "çalgıların kralı". Hem melodi hem armoni çalabilir.'),
  Instrument('akordeon', 'Akordeon', 'Tuşlu',
      'Körüğüyle hava pompalanarak çalınan, tuşlu ve düğmeli taşınabilir bir çalgı. Halk danslarının neşeli sesi.'),
  Instrument('kemence', 'Kemençe', 'Yaylı',
      'Karadeniz\'in ve klasik Türk müziğinin küçük yaylı sazı. Dizde dik tutulur, tırnakla perde basılır.'),
  Instrument('zurna', 'Zurna', 'Üflemeli',
      'Güçlü ve tiz sesli, çift kamışlı halk çalgısı. Davulla birlikte düğünlerin ve şenliklerin ilk çağrısıdır.'),
  Instrument('trompet', 'Trompet', 'Bakır Üflemeli',
      'Pistonlu bakır üflemeli çalgı. Parlak ve güçlü sesiyle cazdan orkestraya, bandolara kadar her yerde.'),
  Instrument('saksafon', 'Saksafon', 'Üflemeli',
      'Metal gövdeli ama tek kamışlı bir üflemeli. Cazın en karakteristik, en "konuşan" seslerinden biri.'),
  Instrument('ukulele', 'Ukulele', 'Telli',
      'Hawaii\'den dünyaya yayılan dört telli küçük gitar. Öğrenmesi kolay, sesi neşeli.'),
  Instrument('elektro_gitar', 'Elektro Gitar', 'Telli',
      'Manyetikleri ve amfisiyle sesini elektrikle güçlendiren gitar. Rock müziğin simgesi.'),
  Instrument('cello', 'Çello', 'Yaylı',
      'Yere dayanarak oturarak çalınan büyük yaylı çalgı. İnsan sesine en çok benzeyen, sıcak ve derin tınısıyla bilinir.'),
  Instrument('arp', 'Arp', 'Telli',
      'Kırk yedi teli ve pedallarıyla parmakla çalınan büyük çalgı. Orkestranın masalsı, ışıltılı sesi.'),
  Instrument('flut', 'Flüt', 'Üflemeli',
      'Yan tutularak üflenen metal flüt. Kuş sesini andıran berrak tınısıyla orkestranın en tiz seslerinden.'),
  Instrument('kaval', 'Kaval', 'Üflemeli',
      'Çobanların yanık sesli, uzun ahşap düdüğü. Anadolu ve Balkan ezgilerinin hüzünlü nefesi.'),
  Instrument('davul', 'Davul', 'Vurmalı',
      'İki yüzü deri kaplı, tokmak ve çubukla çalınan büyük vurmalı çalgı. Zurnayla birlikte düğünlerin, bayramların ve mehter takımının gür sesi.'),
];
