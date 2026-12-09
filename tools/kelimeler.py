"""Kelime havuzunu üretir: lib/words.dart (kolay / orta / zor)."""
import re, sys
from collections import Counter

KOLAY = """
arı kuş bal göl gül dağ yol kar kaş göz diş dil ayı kaz süt çay tuz yağ top kol baş yüz ada kum taş ana zil tel saç
kek çam nar muz kök dal cam kap kış yaz gün fil mum köy boy çan buz kız oda yer gök yay ses söz kan can kat çöl diz
iki beş yıl tas bez saz not ton ray kot ova sis dut ney def maç gol iyi acı zor dar boş duş raf pil
elma kapı okul kuzu kedi ayva erik inek keçi masa saat üzüm yuva dere tepe kale kupa boya halı soba etek anne baba
abla dede amca dayı hala gece yazı kutu ağaç gemi uçak tren otel park müze cuma mavi sarı küpe kurt deve otuz altı
yedi çivi tava kase nane lale ateş hava ocak baca çatı kaya kıyı kuyu ödev ders nota toka kova ipek şişe ayak ağız
omuz kafa kalp sırt fare eşek pide açma ayna iğne mont atkı oyun öğle nine flüt koro marş umut neşe rüya akıl soru
ödül uzun kısa yeni eski kötü ekşi genç dolu açık zarf kart kamp odun vida ahır koşu boks saha para lira vazo kasa
inci kıta ülke dört beyaz
kitap kalem silgi çiçek ekmek armut aslan balık limon deniz kaşık çatal tabak şapka kazak çorap çizme şarkı davul
keman gitar bebek teyze sabah akşam bahar bulut güneş çanta orman nehir şehir köprü sokak araba pazar yeşil siyah
pembe altın gümüş demir yüzük tavuk horoz ördek tilki koyun çorba pilav börek kebap simit helva lokum turşu biber
soğan havuç marul kavun çilek kiraz vişne incir şeker mısır düdük duvar perde yatak fırın bahçe kapak kilit sınıf
tahta sınav karne sekiz dokuz böcek kahve tarak pamuk kulak burun dudak bacak bilek göbek zebra yılan katır şahin
serçe yunus kirpi geyik karga martı hindi sinek reçel köfte döner pasta ayran meyve sebze kabak nohut banyo salon
lamba dolap bıçak tepsi sabun havlu fırça makas iplik düğme ceket palto kemer resim müzik müdür dalga cadde liman
durak banka saray motor taksi vapur tekne metro balon çocuk gelin damat komşu kuzen torun yeğen polis asker pilot
terzi kasap manav yazar türkü kanun ritim sevgi mutlu barış hayal masal bilgi fikir cevap zaman hafta tatil düğün
parti yarış zafer büyük küçük güzel sıcak soğuk hızlı yavaş hafif tatlı tuzlu temiz kirli kolay yaşlı cesur sakin
derin geniş doğru paket fener halat çekiç kürek tohum fidan dergi bilet valiz bavul tenis yüzme güreş takım hakem
forma raket kayak paten ekran mesaj video radyo kablo nisan mayıs şubat eylül kasım tavşan
gömlek piyano yağmur yıldız defter yaprak zürafa maymun kaplan peynir zeytin kaymak salata karpuz toprak koltuk
yastık bardak zambak balkon mutfak mektup bayrak kumsal şelale lahana sözlük gözlük sincap terlik kuyruk parmak
kartal baykuş balina ceylan timsah leylek civciv yoğurt kayısı ananas pırasa pirinç bulgur yorgan kanepe fincan
sürahi elbise cüzdan cetvel harita rüzgar mağara bordo sinema eczane market kamyon sandal kardeş doktor garson şoför
çiftçi berber bakkal ressam avukat melodi solist bayram hediye dakika saniye başarı zengin akıllı neşeli sessiz
parlak yüksek kapalı yanlış gazete takvim futbol basket klavye tablet kamera temmuz haziran
kırmızı turuncu baklava patates domates papatya menekşe tencere anahtar pencere okyanus kelebek öğrenci kavanoz
hastane ıspanak karınca örümcek telefon makarna yumurta fırtına arkadaş misafir hemşire fırıncı şarkıcı balıkçı
bağlama darbuka trompet dostluk kutlama madalya testere traktör satranç penguen papağan kurbağa ahtapot şeftali
bezelye fasulye şemsiye eldiven tiyatro postane lokanta mahalle otobüs tramvay ağustos

ağabey aralık boncuk buğday çakıl çamaşır çamur çimen damla dikiş dilim doğum dolmuş dosya duman dünya düşünce
eğlence fabrika gelecek gölge hamam hayvan heykel hırka ırmak ışık ızgara içecek ikiz ilaç insan işaret kabuk
kafes kalkan kanat kandil kelime kılıç kukla kulübe kumru lastik lezzet makine mandal mangal manzara misket oyuncak
örgü öykü pancar parça piknik rakam robot rozet sandık sayfa sergi sofra sopa sürü tabela tavan tavla tebeşir
terazi topaç tören tuğla uçurtma uyku uzay vagon yaka yangın yapboz yazıcı yelek yelken yemek yokuş yumak zincir
zirve uzaylı yazlık korsan kaptan denizci madenci itfaiye bekçi çoban çiftlik çiçekçi eczacı dişçi memur çırak
usta sihir büyü peri cüce prenses ejderha palyaço kahkaha gülücük sevinç heyecan merak korku hüzün özlem cesaret
gurur sağlık hayat yaşam doğa evren gezegen galaksi uydu kırk elli yirmi altmış yetmiş seksen doksan milyon bin
salı çarşamba perşembe kocaman minicik çizgili renkli benekli tüylü yumuşak kalın ince sivri keskin dürüst cömert
nazik kibar sabırlı tembel uykulu serin bulutlu güneşli karlı sisli ıslak kuru taze olgun kokulu sert gülüş
otogar otopark garaj bulvar trafik levha pelerin parfüm mendil kolonya termos dürbün astronot meteor

ütü askı önlük peçete tişört şort mayo bere kask kravat cep yün dama tavla zar kaydırak seksek körebe maraton
karate okçuluk hokey golf penaltı korner şampiyon turnuva final stadyum seyirci taraftar şurup hap aşı grip nezle
öksürük vitamin minibüs karavan yat kano feribot uçurum lise kreş villa kuaför kitapçı pastane restoran büfe kantin
mağaza baraj kanal kartopu buzdağı kasırga hortum poğaça çörek kraker gofret puding jöle hoşaf kaşar salça ketçap
mayonez hardal omlet kısır piyaz mücver erişte kivi avokado mango brokoli turp petek arı kovan sayı toplama çıkarma
çarpma bölme üçgen kare daire çember küre koni piramit altıgen metre gram kilo litre harf hece cümle başlık bölüm
şair günlük haber krem gri bej lila haki turkuaz kaban sandalet zımba ataş raptiye klasör atlas pastel pergel
gönye yerküre bisküvi deney bitki hücre atom tempo akor pena opera bale beste nakarat
"""

ORTA = """
çiy tan güz koy ark ılık yem pul kas tay oya çit sap şiş fes hal tür yaş
dana öküz lama çita kuğu roka tere meşe tipi bora ezme tost cips boza kola eşik avlu priz duş inci lira kıta tüy
kafe bina kule bina asır ahır ambar kümes saman zarf pusula
kirpik yanak çene boyun göğüs karın topuk tırnak avuç yumruk kemik deri nefes çelik elmas yakut mercan granit
çeşme havuz tünel patika kavşak meydan çarşı dükkan vitrin fatura kuruş define cadı? kumbara
yayla plato sınır kasaba kanyon volkan körfez boğaz sahil akıntı gelgit ekvator kutup kuzey güney doğu batı
dolu kırağı meltem poyraz lodos sağanak şimşek mevsim öğlen ikindi şafak ilkbahar sonbahar yıldırım
istakoz yengeç midye karides hamsi palamut levrek alabalık sazan flamingo tavus keklik kanarya köstebek porsuk
çakal sırtlan leopar panda koala kanguru kısrak buzağı manda oğlak solucan çekirge yusufçuk akrep
karanfil nergis orkide kardelen begonya lavanta fesleğen maydanoz dereotu kekik biberiye ıhlamur kavak söğüt
çınar servi palmiye bambu sarmaşık yosun mantar kaktüs diken tomurcuk polen
mantı sarma dolma kumpir menemen sucuk pastırma kavurma güveç gözleme bazlama katmer künefe sütlaç aşure kadayıf
revani tulumba lokma irmik turta sandviç pizza şehriye tarhana cacık humus tahin pekmez krema şerbet salep şalgam
gazoz fındık ceviz badem fıstık leblebi çekirdek kestane hurma tereyağ
parfüm macun bornoz pijama çarşaf minder kilim sehpa saksı avize musluk lavabo küvet bilezik kolye sepet torba
ajanda çekmece kağıt defne
mürekkep kibrit çadır yorgan zümrüt kristal mermer hazine
tambur kaval akordeon orkestra hikaye roman şiir
voleybol bisiklet internet fotoğraf kumanda istasyon apartman pantolon ayakkabı sandalye merdiven çikolata
dondurma kurabiye limonata portakal mercimek patlıcan sarımsak gergedan güvercin
ekim mart ocak aralık
teneffüs çalışkan karanlık aydınlık lacivert eflatun kahvaltı akşamüstü

bostan cevher çardak çeltik değnek demlik destek diploma emzik erzak eşarp evrak eyer fıçı filiz firma fişek
gemici gezgin gönül hamak hançer harman ihtiyar ilmek iskele kadife karakol kazma kervan kese konak konser kovan
köpük kraliçe kral kurdele kuşak kuyumcu leğen maşa merhem mühür nişan olta örtü otlak pabuç papyon paspas patik
pınar poşet somun sığır sirke şamdan şerit tabure tahıl tasma tulum turna tuzluk tüccar telsiz yalı yamaç yemiş
bisküvi çerçeve davetiye defile eğitmen kaplıca kapıcı kaleci kılavuz kitaplık postacı şampuan tarçın zeybek
tasarım çalgıcı sihirbaz akrobat dansçı kemancı piyanist gitarist besteci masalcı kahraman şövalye padişah sultan
vezir paşa dev kasiyer kalfa teleskop mıknatıs kahveci çaycı simitçi börekçi kebapçı gökdelen kaldırım terminal
çıkmaz öfke utanç şaşkın mutluluk tebessüm özgürlük

kevgir rende matara çakmak çakı gübre tırmık orak tırpan dirgen komodin gardırop faraş deterjan bulaşık kürdan
biberlik şekerlik tuval palet iletki abaküs fermuar dantel keten tayt bone iskambil atletizm halter eskrim sörf
dalış bilardo ragbi beyzbol hentbol ofsayt antrenör podyum tribün sargı alçı kamyonet römork limuzin kızak füze
şilep tanker planör paraşüt zeplin belediye fakülte kampüs köşk türbe kırtasiye çağlayan kaynak gölet bent delta
resif kayalık doruk bozkır mera koru sera ağıl buzul çığ pus taşkın kuraklık esinti galeta akide hoşaf kefir lor
çökelek margarin sumak vanilya krep haşlama kızartma yahni türlü musakka haydari ahududu kızılcık greyfurt enginar
kereviz pazı semizotu bakla börülce burgu mızrap pedal metronom akort solfej porte senfoni sonat konçerto arya
koral güfte mısra dize uyak kafiye mercek molekül kesir silindir prizma beşgen ondalık yüzde oran denklem grafik
ölçek paragraf metin özet deneme makale anı gezi fuşya bronz
"""

ZOR = """
ardıç ladin sansar kırlangıç bıldırcın gelincik ağaçkakan bukalemun kertenkele
meşale ufuk kervan han kemer sütun kubbe minare çini nakış ebru hat tezhip
tespih seccade kandil fener semaver cezve ibrik testi küp hasır
kehribar akik firuze safir
sünger mercan 
labirent pusula usturlap dürbün mikroskop teleskop mıknatıs
yelken dümen çapa iskele kaptan tayfa rota
mozaik heykel tablo fresk portre
sarnıç kervansaray kale burç hendek
kaftan cübbe fes şalvar yelek
nişasta maya ekşimsi tarçın karanfil zencefil zerdeçal safran kimyon susam
çömlek testi bakraç kazan kepçe süzgeç oklava
ilham sabır vefa merak hayret sükut huzur
efsane destan mani ninni bilmece tekerleme atasözü
yankı ahenk nağme makam usul
gökada gezegen kuyrukluyıldız meteor yörünge
"""


def tr_upper(s):
    return s.replace('i', 'İ').replace('ı', 'I').upper()


def parse(block):
    words = []
    for w in block.split():
        w = w.strip()
        if not w or '?' in w:
            continue
        words.append(tr_upper(w))
    return words


def main():
    seen = set()
    tiers = {}
    for name, block in (('kolay', KOLAY), ('orta', ORTA), ('zor', ZOR)):
        out = []
        for w in parse(block):
            if w in seen or not (3 <= len(w) <= 7):
                continue
            assert re.fullmatch('[A-ZÇĞİÖŞÜ]+', w), w
            seen.add(w)
            out.append(w)
        tiers[name] = out
        print(name, len(out), sorted(Counter(len(x) for x in out).items()))
    print('TOPLAM', sum(len(v) for v in tiers.values()))
    lines = ['// Bu dosya tools/kelimeler.py ile üretildi. Kelime eklemek için listeye',
             '// BÜYÜK harfle yazman yeterli (3–7 harf).', '']
    names = {'kolay': 'kolayKelimeler', 'orta': 'ortaKelimeler', 'zor': 'zorKelimeler'}
    for k, var in names.items():
        lines.append(f'const List<String> {var} = [')
        ws = tiers[k]
        for i in range(0, len(ws), 10):
            lines.append('  ' + ' '.join(f"'{w}'," for w in ws[i:i + 10]))
        lines.append('];')
        lines.append('')
    with open(sys.argv[1], 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines))


main()
