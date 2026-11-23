import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum AppLocale { tr, en }

class LocaleController extends StateNotifier<AppLocale> {
  static const _key = 'myparkzone_locale';
  final FlutterSecureStorage _storage;

  LocaleController(this._storage) : super(AppLocale.tr) {
    _load();
  }

  Future<void> _load() async {
    try {
      final saved = await _storage.read(key: _key);
      if (saved == 'en') {
        state = AppLocale.en;
      } else if (saved == 'tr') {
        state = AppLocale.tr;
      }
    } catch (_) {}
  }

  Future<void> toggle() async {
    final next = state == AppLocale.tr ? AppLocale.en : AppLocale.tr;
    state = next;
    try {
      await _storage.write(key: _key, value: next.name);
    } catch (_) {}
  }

  Future<void> setLocale(AppLocale locale) async {
    state = locale;
    try {
      await _storage.write(key: _key, value: locale.name);
    } catch (_) {}
  }
}

final localeProvider =
    StateNotifierProvider<LocaleController, AppLocale>((ref) {
  const storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  return LocaleController(storage);
});

final stringsProvider = Provider<AppStrings>((ref) {
  final locale = ref.watch(localeProvider);
  return AppStrings(locale);
});

class AppStrings {
  final AppLocale locale;

  const AppStrings(this.locale);

  bool get isTr => locale == AppLocale.tr;
  String get langCode => isTr ? 'TR' : 'EN';

  // Navigation
  String get navExplore => isTr ? 'Keşfet' : 'Explore';
  String get navMySquad => isTr ? 'Takımım' : 'My Squad';
  String get navBaller => isTr ? 'Profil' : 'Baller';

  // Auth
  String get slogan => isTr ? 'SOKAKLARIN HAKİMİ OL' : 'OWN THE BLACKTOP';
  String get signInTitle => isTr ? 'GİRİŞ YAP' : 'SIGN IN';
  String get signInSubtitle => isTr
      ? 'Yakınındaki sahaları keşfet, takımını kur, maça çık.'
      : 'Find nearby courts, rep your squad, and lock in runs.';
  String get emailLabel => isTr ? 'E-posta' : 'Email';
  String get passwordLabel => isTr ? 'Şifre' : 'Password';
  String get usernameLabel => isTr ? 'Kullanıcı Adı' : 'Username';
  String get positionLabel => isTr ? 'Pozisyon' : 'Position';
  String get heightLabel => isTr ? 'Boy (cm)' : 'Height (cm)';
  String get stepOnCourt => isTr ? 'SAHAYA ÇIK' : 'STEP ON THE COURT';
  String get newToApp =>
      isTr ? 'MyParkZone\'da yeni misin? ' : 'New to MyParkZone? ';
  String get createAccount => isTr ? 'Hesap Oluştur' : 'Create Account';
  String get alreadyHaveAccount =>
      isTr ? 'Zaten hesabın var mı? ' : 'Already have an account? ';
  String get signInLink => isTr ? 'Giriş Yap' : 'Sign In';
  String get registerAppBar =>
      isTr ? 'OYUNCU KAYDI' : 'PLAYER REGISTRATION';
  String get createBallerProfile =>
      isTr ? 'OYUNCU PROFİLİNİ OLUŞTUR' : 'CREATE YOUR BALLER PROFILE';
  String get registerSubtitle => isTr
      ? 'Kullanıcı adını ve boy/pozisyon bilgini seç, sokak maçlarına katıl.'
      : 'Set your handle and court stats to join squads and pickup runs.';
  String get joinMyParkZone =>
      isTr ? 'MYPARKZONE\'A KATIL' : 'JOIN MYPARKZONE';

  // Map & Courts
  String get radarTitle => isTr ? 'MYPARKZONE RADAR' : 'MYPARKZONE RADAR';
  String courtsActiveInRange(int count) => isTr
      ? '$count aktif saha menzilde'
      : '$count courts active in range';
  String get filterAll => isTr ? 'TÜM SAHALAR' : 'ALL COURTS';
  String get filterLive => isTr ? '🔥 CANLI' : '🔥 LIVE NOW';
  String get filterOpen => isTr ? '⚡ AÇIK MAÇLAR' : '⚡ OPEN RUNS';
  String get filterTartan => isTr ? '🏀 TARTAN' : '🏀 TARTAN';
  String get addCourt => isTr ? 'SAHA EKLE' : 'ADD COURT';
  String get cancel => isTr ? 'İPTAL' : 'CANCEL';
  String get confirmPin => isTr ? 'KONUMU ONAYLA' : 'CONFIRM PIN';
  String get panMapPrompt => isTr
      ? 'PİNİ KONUMLANDIRMAK İÇİN HARİTAYI KAYDIR'
      : 'PAN MAP TO POSITION COURT PIN';
  String get tapToExplore =>
      isTr ? 'Sahayı incele →' : 'Tap to explore court →';
  String get directions => isTr ? 'Yol Tarifi' : 'Directions';
  String get onCourtNow => isTr ? 'SAHADA ŞU AN' : 'ON COURT NOW';
  String get checkIn => isTr ? 'SAHADAYIM' : 'CHECK IN';
  String get checkOut => isTr ? 'AYRIL' : 'CHECK OUT';
  String get upcomingRuns =>
      isTr ? 'YAKLAŞAN MAÇLAR' : 'UPCOMING RUNS & MATCHES';
  String scheduledCount(int count) =>
      isTr ? '$count PLANLI' : '$count SCHEDULED';
  String get noUpcomingMatches => isTr
      ? 'Henüz planlı maç yok. Bu sahada ilk maçı sen aç!'
      : 'No upcoming matches yet. Be the first squad to claim this court!';
  String get scheduleMatchHere =>
      isTr ? 'Bu Sahada Maç Planla' : 'Schedule a Match Here';
  String get challenge => isTr ? 'Meydan Oku' : 'Challenge';
  String get soloJoin => isTr ? '+1 Tek Katıl' : '+1 Solo Join';
  String get hoops => isTr ? 'POTA' : 'HOOPS';
  String get ballersLive => isTr ? 'CANLI OYUNCU' : 'BALLERS LIVE';

  // Teams & Squad
  String get mySquadTitle => isTr ? 'TAKIMIM' : 'MY SQUAD';
  String get joinCode => isTr ? 'KODLA KATIL' : 'JOIN CODE';
  String get noSquadYet => isTr ? 'HENÜZ TAKIMIN YOK' : 'NO SQUAD YET';
  String get noSquadSubtitle => isTr
      ? 'Kendi formanla sokak basketbolu takımını kur veya arkadaşının davet koduyla katıl.'
      : 'Create your own streetball squad with custom jerseys or join a friend\'s team using an invite code.';
  String get createSquadCta =>
      isTr ? 'TAKIM KUR & FORMA TASARLA' : 'CREATE SQUAD & DESIGN JERSEY';
  String get joinViaCodeCta =>
      isTr ? 'DAVET KODUYLA TAKIMA KATIL' : 'JOIN SQUAD VIA INVITE CODE';
  String get inviteCodeLabel => isTr ? 'DAVET KODU' : 'INVITE CODE';
  String get copyInviteCode => isTr ? 'Kodu Kopyala' : 'Copy Invite Code';
  String get squadRoster => isTr ? 'TAKIM KADROSU' : 'SQUAD ROSTER';
  String get leaderboardTitle =>
      isTr ? 'EN İYİ TAKIMLAR • STREET CRED' : 'TOP SQUADS • STREET CRED';

  // Baller Profile & Matches
  String get ballerProfileTitle => isTr ? 'OYUNCU PROFİLİ' : 'BALLER PROFILE';
  String get editAvatar => isTr ? 'AVATAR DÜZENLE' : 'EDIT AVATAR';
  String get editJersey => isTr ? 'FORMA DÜZENLE' : 'EDIT JERSEY';
  String get myRunsTitle =>
      isTr ? 'PLANLI & TAMAMLANAN MAÇLARIM' : 'MY SCHEDULED & COMPLETED RUNS';
  String runsCount(int count) => isTr ? '$count MAÇ' : '$count RUNS';
  String get noScheduledYet => isTr
      ? 'Henüz planlı maçın yok. Haritadan saha seçip maç aç veya katıl!'
      : 'No scheduled matches yet. Head to the Map to schedule or join a run!';
  String get lobbyChat => isTr ? 'MAÇ SOHBETİ' : 'LOBBY CHAT';
  String get finishAndScore => isTr ? 'SKOR GİR' : 'FINISH & SCORE';
  String get confirmScore => isTr ? 'SKORU ONAYLA' : 'CONFIRM SCORE';
  String get waitingOpponentConfirm =>
      isTr ? 'Rakip Kaptan Onayı Bekleniyor' : 'Awaiting Opponent Approval';
  String get deleteAccount => isTr ? 'HESABI SİL' : 'DELETE ACCOUNT';
  String get deleteAccountTitle =>
      isTr ? 'HESAP SİLİNSİN Mİ?' : 'DELETE ACCOUNT?';
  String get deleteAccountBody => isTr
      ? 'MyParkZone profilin, avatarın ve check-in kayıtların kalıcı olarak silinecek. Bu işlem geri alınamaz.'
      : 'This will permanently delete your MyParkZone profile, avatar, and check-ins. This action cannot be undone.';
  String get deleteForever => isTr ? 'KALICI SİL' : 'DELETE FOREVER';

  // Avatar & Jersey Studio
  String get studioTitle =>
      isTr ? 'AVATAR & FORMA STÜDYOSU' : 'AVATAR & JERSEY STUDIO';
  String get avatarEditorTab => isTr ? 'AVATAR' : 'AVATAR EDITOR';
  String get teamJerseyTab => isTr ? 'TAKIM & FORMA' : 'TEAM & JERSEY';
  String get saveAvatarBtn =>
      isTr ? 'AVATAR & İSTATİSTİKLERİ KAYDET' : 'SAVE AVATAR & STATS';
  String get saving => isTr ? 'KAYDEDİLİYOR...' : 'SAVING...';
  String get catSkin => isTr ? 'TEN' : 'SKIN';
  String get catHair => isTr ? 'SAÇ' : 'HAIR';
  String get catBeard => isTr ? 'SAKAL' : 'BEARD';
  String get catGear => isTr ? 'AKSESUAR' : 'GEAR';
  String get catStats => isTr ? 'FİZİK' : 'STATS';
  String get catIdentity => isTr ? 'KİMLİK' : 'IDENTITY';
  String get catJersey => isTr ? 'FORMA' : 'JERSEY';
  String get catLogo => isTr ? 'LOGO' : 'LOGO';

  // Court Conditions (P2)
  String get nightLights => isTr ? 'IŞIKLI' : 'NIGHT LIGHTS';
  String get noLights => isTr ? 'IŞIK YOK' : 'NO LIGHTS';
  String get netsOk => isTr ? 'FİLELİ' : 'NETS OK';
  String get noNets => isTr ? 'FİLESİZ' : 'NO NETS';
  String surfaceScore(int q) => isTr ? 'ZEMİN $q/5' : 'SURFACE $q/5';
  String get reportCondition =>
      isTr ? 'SAHA DURUMUNU GÜNCELLE' : 'UPDATE COURT CONDITION';
  String get nightLightingQuestion =>
      isTr ? 'Gece ışıklandırması çalışıyor mu?' : 'Working night lighting?';
  String get netsQuestion =>
      isTr ? 'Pota fileleri sağlam mı?' : 'Are rim nets intact?';
  String get surfaceQualityLabel =>
      isTr ? 'Zemin Kalitesi (1-5)' : 'Surface Quality (1-5)';
  String get saveCondition => isTr ? 'DURUMU KAYDET' : 'SAVE CONDITION';
  String get conditionUpdatedMsg => isTr
      ? 'Saha durumu güncellendi! Teşekkürler.'
      : 'Court condition updated! Thanks for reporting.';

  // Password Reset (P2)
  String get forgotPasswordLink =>
      isTr ? 'Şifremi Unuttum?' : 'Forgot Password?';
  String get resetPasswordTitle =>
      isTr ? 'ŞİFRE SIFIRLAMA' : 'RESET PASSWORD';
  String get resetStep1Hint => isTr
      ? 'Kayıtlı e-posta adresini gir, 6 haneli sıfırlama kodu gönderelim.'
      : 'Enter your registered email to receive a 6-digit reset code.';
  String get sendResetCode => isTr ? 'KOD GÖNDER' : 'SEND CODE';
  String get resetCodeLabel =>
      isTr ? '6 Haneli Sıfırlama Kodu' : '6-Digit Reset Code';
  String get newPasswordLabel =>
      isTr ? 'Yeni Şifre (en az 8 karakter)' : 'New Password (min 8 chars)';
  String get updatePasswordBtn =>
      isTr ? 'ŞİFREYİ GÜNCELLE' : 'UPDATE PASSWORD';
  String get passwordUpdatedMsg => isTr
      ? 'Şifren güncellendi! Yeni şifrenle giriş yapabilirsin.'
      : 'Password updated! You can now sign in with your new password.';

  // Legal & Store Compliance (Privacy Policy, Terms, UGC Moderation)
  String get privacyPolicy => isTr ? 'Gizlilik Politikası' : 'Privacy Policy';
  String get termsOfUse => isTr ? 'Kullanım Koşulları' : 'Terms of Use';
  String get legalAgreementPrefix => isTr
      ? 'Devam ederek kabul etmiş olursun: '
      : 'By continuing, you agree to our ';
  String get reportMessage => isTr ? 'Mesajı Şikayet Et' : 'Report Message';
  String get blockUser => isTr ? 'Kullanıcıyı Engelle' : 'Block User';
  String get reportSubmittedMsg => isTr
      ? 'Şikayetiniz inceleme ekibine iletildi.'
      : 'Report submitted for moderation review.';
  String userBlockedMsg(String username) => isTr
      ? '@$username engellendi. Mesajları artık gizlenecek.'
      : '@$username has been blocked. Their messages are now hidden.';
}
