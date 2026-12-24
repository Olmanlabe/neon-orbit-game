class PatchNote {
  final String version;
  final String title;
  final List<String> changes;

  const PatchNote({
    required this.version,
    required this.title,
    required this.changes,
  });
}

const String kOrbelisVersion = 'v3.7.1';

const List<PatchNote> orbelisPatchNotes = [
  PatchNote(
    version: 'v3.7.1',
    title: 'Arayüz Yerleşim & Tıklama Düzeltmesi',
    changes: [
      'Mağaza kartlarında Yıldız Cilası (★) butonu ve Prestij/Mitik rozetleri önizleme kutusunun tamamen üstüne ayrı bir satıra alındı; çakışma ve tıklanamama sorunu giderildi.',
      'Ana Menüdeki Başlangıç Hazırlığı güçlendirmeleri ekrana tam sığacak şekilde eşit genişlikli 2 satırlı kompakt yapıya geçirildi ve "SON EL" paylaşım kartı çakışmaması için yukarı taşındı.',
    ],
  ),
  PatchNote(
    version: 'v3.7.0',
    title: 'Yıldız Cilası (★), Kozmik Sunak, Orbelis Anıtı & Başlangıç Hazırlığı',
    changes: [
      'Kozmetik Yıldız Cilası (★): Mağazada sahip olduğun tüm tema, küre, kuyruk, düğüm ve efektleri ekstra ♦ ile Yıldız Cilalı (★) seviyeye yükseltebilirsin; oyun içinde özel altın-prizma yıldız tacı, parlayan telkari halkalar ve elmas yıldız tozları eklenir.',
      'Başlangıç Hazırlığı: Klasik ve 60sn modda tura başlamadan önce tek kullanımlık Kalkan (80 ♦), Hızlı Tırmanış — 15. Düğüm (150 ♦) veya Çift Hasat 2x ♦ (200 ♦) güçlendirmeleri seçilebilir.',
      'Kozmik Sunak: İstatistikler ekranında artan ♦ birikimini kalıcı Yükseliş XP’sine dönüştürebilirsin.',
      'Orbelis Anıtı: İstatistikler ekranında sonsuz seviye yükseltilebilen ve seviye arttıkça görsel olarak evrimleşen prestij anıtı eklendi; anıt seviyesi paylaşılan Skor Kartında da görünür.',
      'Görev Yenileme (100 ♦) eklendi ve oyuna devam etme (dirilme) ücreti güncel ekonomiye göre 150 ♦ olarak dengelendi.',
    ],
  ),
  PatchNote(
    version: 'v3.6.5',
    title: 'Kozmik Yükseliş (Prestij), Dev Göktaşı Hedefleme & Ekonomi İnce Ayarı',
    changes: [
      'Kozmik Yükseliş Sistemi: 8. kademeyi (150.000 XP) tamamlayınca "Yükseliş I, II, III..." mertebesine çıkıp rütbe merdivenini yeniden tırmanabilirsin; Yükseliş unvanı Ana Menü, İstatistikler ve Skor Kartında görünür.',
      'Akıllı Göktaşı Hedefleme: Dev göktaşı artık bulunduğun yerin altına değil, doğrudan 2–3 düğüm ilerideki tırmanış yoluna nişan alarak gelir.',
      'Dev Göktaşı Animasyon Yenilemesi: Çok daha büyük gövde, hareketli uyarı okları ve daralan hedef halkası, 3 katmanlı dalgalanan alev kuyruğu, çift süpersonik şok dalgası, dönen uydu taşları ve geçiş anında hafif ekran sarsıntısı eklendi.',
      'Promosyon kod ödülleri güncel mağaza ekonomisine göre yeniden dengelendi.',
    ],
  ),
  PatchNote(
    version: 'v3.6.0',
    title: 'Tema Müzikleri, Görsel Kozmik Olaylar, Dev Göktaşı & Kozmik Rütbeler',
    changes: [
      'Temaya Özel Ses & Müzik Profilleri: Üst düzey temalar (İmparatorluk Altını, Kozmik Prizma, Yıldız İmparatoru ve özellikle Mitik Kozmik Kronos) artık kendi özel müzik armonisi ve ses dokusuyla çalar; seslerin yarıda kesilmemesi için yumuşak sönümleme ve sessizlik tamponu eklendi.',
      'Nefes Ritmi (Altın Akış Koridoru): Yoğun dalgalar arasında her 12 düğümde bir 3 temiz, lazersiz ritim düğümü açılarak kombo toplama ve akış hissi güçlendirildi.',
      'Dev Erimiş Göktaşı: Yüksek irtifadaki göktaşı çok daha büyük, hızlı ve kaçması zor hale getirildi; dönen lav çatlaklı gövde, plazma şok yayı ve çok katmanlı ateş kuyruğuyla yenilendi.',
      'Görsel Kozmik Etkinlikler: Oynanışa dokunmadan gökyüzünde zaman zaman Güneş Tutulması, Yıldız Yağmuru ve Kuzey Işıkları şölenleri belirir.',
      '8 Kademeli Kozmik Rütbe Sistemi: Skor, kombo, yerçekimi sapanı, kırılan kalkan ve rozetlerle yükselen kalıcı rütbe sistemi Ana Menü, İstatistikler (tüm 8 kademe listesi) ve Skor Kartına eklendi.',
    ],
  ),
  PatchNote(
    version: 'v3.5.1',
    title: 'Kronos Seti Görsel Yenileme & Ekonomi İnce Ayarı',
    changes: [
      'Mitik Kronos setindeki kuyruk ("Zaman Yarığı": kronometre cetveli, paralel altın-camgöbeği raylar ve süzülen saat halkaları) ve efekt ("Kronos Mührü": dönen 4 usturlab yayı, sekizgen zaman çerçevesi ve 4 pusula oku) tamamen özgün tasarımla yenilendi.',
      'Mağaza fiyatları daha dengeli bir ilerleme eğrisine çekildi.',
    ],
  ),
  PatchNote(
    version: 'v3.5.0',
    title: 'Mitik "Kronos Senfonisi" Seti & Ekonomi Güncellemesi',
    changes: [
      'Yeni 5 parçalık ultra nadir MİTİK "Kronos Senfonisi" seti eklendi: Kozmik Kronos teması (dönen dev gök haritası arka planı), Zaman Çekirdeği küresi (çift 3B jiroskop halka), Zaman Yarığı izi, Ebedi Saat Kulesi düğümü (canlı akrep-yelkovan) ve Kronos Mührü efekti.',
      'Mağaza ekonomisi tüm bonus ödüller korunarak yeniden dengelendi.',
    ],
  ),
  PatchNote(
    version: 'v3.4.0',
    title: 'İtici Düğüm, Pulsar, Çatlayan Düğüm, Göktaşı & İrtifa Katmanları',
    changes: [
      'Yeni İtici (Anti-Yerçekimi) Düğüm: Ters kare yasasıyla dışa iten buz-mavi alan ve yaratıcı "İTİCİ SEKMESİ!" atışları.',
      'Yeni Pulsar (Nabız) Düğümü: Altın nabız zirvesinde fırlayınca "PULSAR İTKİSİ!" ile ekstra hız ve geçici lazer kırma zırhı.',
      'Yeni Çatlayan (Kırılgan) Düğüm: Üzerine inince çatlar, fırladıktan 0.45 sn sonra parçalanıp yok olur (+45 puan).',
      'İrtifa Katmanları: Atmosfer → Yörünge → Nebula → Derin Uzay → Tekillik boyunca arka plan ve kozmik bulutsular canlı evrilir.',
      'Açısal Momentum Bonusu (TEĞET İTKİSİ!): Yörünge dönüş yönüyle uyumlu atışlarda ekstra hız ve puan.',
      'Akrobasi / Stil Zinciri: Aynı uçuşta 2+ tekniği birleştirince KOZMİK / EFSANEVİ AKROBASİ bonusu.',
      'Nişan çizgisinde duvar sekme işareti & itici/çekici renk ipuçları, yüksek irtifada Derin Uzay Göktaşı ve ekran altı anında ölüm düzeltmesi.',
    ],
  ),
  PatchNote(
    version: 'v3.3.0',
    title: 'Ters Kare Yerçekimi, Gama Radyasyonu & Işık Momentumu',
    changes: [
      'Gerçek Ters Kare Yasası yerçekimi: Mor düğümler geniş alanda hıza ve yakınlığa göre güçlü sapan bükülmesi veya yörüngeye çekim uygular.',
      'Sarı (Hazine/Geçit) düğümler daha dar ama daha güçlü yerçekimi alanına kavuştu.',
      'Noktalı dış çekim çizgisinin altına yavaş giren küre artık beklemeden doğrudan yörüngeye yerleşir.',
      'İkiz Yörünge (kütle kilitli) sistemlerin bazılarının ortak kütle merkezi artık yatayda hareket edebilir.',
      'Alttaki alan "Gama Radyasyonu" adını aldı; yükselme hızı yavaşlatıldı ve uçuş/düşüş sırasında dibine yapışması engellendi.',
      'Solucan deliğinden (Portal) çıkışta momentum korunup hız 2 katına çıkar (2x HIZ!) ve ışınlanma anındaki Gama ölüm hatası giderildi.',
    ],
  ),
  PatchNote(
    version: 'v3.2.0',
    title: 'Prestij Seti, Usta Modu, Tur Unvanı & Gelişim Grafiği',
    changes: [
      '5 parçalık Görevli Prestij Seti eklendi: Yıldız İmparatoru teması (20.000 Puan), Karadelik küresi (15 Yerçekimi Sapanı), Süpernova izi (x18 Kombo), Göksel Mühür düğümü (40 Lazer Kalkanı) ve Kıyamet Halkası efekti (Usta Modda 5.000 Puan).',
      'Yeni 5. Oyun Modu — Usta (Hardcore): Daha dar ve hızlı yörüngeler, sıkı lazerler, dirilme yok; karşılığında 2x puan ve 2x ♦.',
      'Dinamik Tur Unvanı: Oyun sonu ekranında ve paylaşılan PNG Skor Kartında oynayış tarzına göre özel unvan (Yerçekimi Bükücü, Lazer Avcısı, Kombo Makinesi vb.).',
      'İstatistikler ekranına son 10 oyunun puan grafiği (Sparkline) eklendi.',
    ],
  ),
  PatchNote(
    version: 'v3.1.0',
    title: 'İkiz Yörüngeler, Meydan Okuma & Yama Notları',
    changes: [
      'Arkadaşa Meydan Okuma: Aynı harita ve hedef skorla link veya kod (ORB-XXXX) paylaşarak yarışma eklendi.',
      'YERÇEKİMİ SAPANI! bonusu: Bir düğümün çekim alanından hızla bükülüp başka düğüme inince +3 ♦ ve ekstra kombo.',
      'Yeni nadir İkiz Yörünge (Binary) düğümleri: 20+ düğümden sonra birbirinin etrafında dönen ikiz uydular.',
      'Yüksek hızlı atışlarda ve Süper Fırlatma sırasında zarif kenar hız çizgileri eklendi.',
      'Ayarlar menüsüne tüm sürüm geçmişini görebileceğin Yama Notları eklendi.',
    ],
  ),
  PatchNote(
    version: 'v3.0.0',
    title: 'Evrensel Yerçekimi Alanları',
    changes: [
      'Tüm düğümlerin dışına taşan hıza duyarlı yerçekimi alanı eklendi (hızlı topu büker, yavaş topu yörüngeye çeker).',
      'Nişan önizleme noktaları artık yerçekimi bükülmesini canlı gösteriyor.',
      'Çekim alanına girildiğinde parlayan halka ve çekim bağı efekti eklendi.',
    ],
  ),
  PatchNote(
    version: 'v2.9.0',
    title: 'iPhone Web App & Arayüz Cilası',
    changes: [
      'iPhone Safari PWA uyumlu tam Web App sürümü (yerel kayıt, Web Audio ses, iOS paylaşım) yayınlandı.',
      'Tüm buton ve kart renkleri koyu-aydınlık her temada yüksek kontrastlı sade palete çekildi.',
      'Günlük mod skor taşması düzeltildi ve buton basma mikro-animasyonları cilalandı.',
    ],
  ),
  PatchNote(
    version: 'v2.8.0',
    title: 'Yeni Koyu Logo, Günün Kuralı & Süper Fırlatma',
    changes: [
      'Oyun içi gerçek görsel dilden tasarlanan yeni koyu tema Orbelis logosu eklendi.',
      'Günlük Yörünge moduna her gün değişen 4 özel kural (Elmas Yağmuru, Hızlı Yörüngeler, Lazer Fırtınası, Süper Sıçrayış) eklendi.',
      'Nadir Süper Fırlatma (Boost) düğümü, Duraklatma ekranında Yeniden Başlat kısayolu ve Rekora Kalan Düğüm rozeti eklendi.',
    ],
  ),
  PatchNote(
    version: 'v2.7.0',
    title: 'Başarım Bildirimleri & Çekiş Hassasiyeti',
    changes: [
      'Oyun içi başarım ve görev açıldığında üstten kayan altın bildirim bandı eklendi.',
      'Ayarlar menüsüne Normal / Hassas sapan çekiş hassasiyeti eklendi.',
      'Sprint son 10 saniye ses+nabız gerilimi ve rekor çizgisi altın parıltısı eklendi.',
    ],
  ),
  PatchNote(
    version: 'v2.6.0',
    title: 'Son El Fotoğraf Çerçevesi & Akıllı Duraklatma',
    changes: [
      'Ana ekrana son eli tek tıkla paylaşabileceğin Polaroid fotoğraf çerçevesi eklendi.',
      'Arka plana geçince otomatik duraklatma, Android geri tuşu desteği ve Revive sonrası 3-2-1 geri sayım eklendi.',
      'Müzik, Ses Efektleri ve Titreşim ayarları birbirinden ayrıldı.',
    ],
  ),
  PatchNote(
    version: 'v2.5.0',
    title: 'Yeni Duraklatma Popup\'ı & Paylaşım Butonu',
    changes: [
      'Oyun içi özel duraklatma butonu, merkezde animasyonlu popup ve 3-2-1 geri sayımlı devam etme eklendi.',
      'Oyun sonu ekranındaki Skoru Paylaş butonu büyük ve belirgin hale getirildi.',
    ],
  ),
  PatchNote(
    version: 'v2.3.0',
    title: 'Günlük Seri, Hazine Düğümü & Stüdyo Sesler',
    changes: [
      '7 günlük artan ödüllü Günlük Seri sistemi ve 6 elmaslı altın yol çıkaran Hazine Düğümü eklendi.',
      'Kristal marimba & arp tabanlı yumuşak ses motoru eklendi.',
    ],
  ),
  PatchNote(
    version: 'v2.2.0',
    title: 'Etkileşimli Eğitim, Risk=Ödül & Skor Kartı',
    changes: [
      '4 adımlı etkileşimli kontrol eğitimi, Çift Atlayış / Sekme Ustası bonusları ve PNG Skor Kartı paylaşımı eklendi.',
    ],
  ),
  PatchNote(
    version: 'v2.0.0',
    title: 'Orbelis Kimliği, Mağaza & 120 FPS Optimizasyon',
    changes: [
      'Tam ekran Mağaza ve İstatistik sayfaları, 60/120 FPS sıfır-blur grafik motoru, akıcı açılış introsı ve 4 oyun modu eklendi.',
    ],
  ),
];
