import 'package:flutter/material.dart' as m;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../main.dart';

const languageNames = {'en': 'English', 'ms': 'Bahasa Melayu', 'zh': '中文 (Mandarin)'};
final appLocale = m.ValueNotifier(const m.Locale('en'));

/// Call once in main(), after Supabase.initialize.
void initLanguage() {
  void apply(User? user) {
    final code = user?.userMetadata?['lang'];
    if (languageNames.containsKey(code)) appLocale.value = m.Locale(code as String);
  }

  apply(supabase.auth.currentUser);
  supabase.auth.onAuthStateChange.listen((s) => apply(s.session?.user));
}

Future<void> setLanguage(String name) async {
  final code = languageNames.entries.firstWhere((e) => e.value == name).key;
  appLocale.value = m.Locale(code);
  if (supabase.auth.currentUser == null) return;
  try {
    await supabase.auth.updateUser(UserAttributes(data: {'lang': code}));
  } catch (e) {
    m.debugPrint('Could not save language: $e');
  }
}

extension Translate on m.BuildContext {
  String tr(String text) {
    final code = m.Localizations.localeOf(this).languageCode;
    if (code == 'en') return text;
    final i = code == 'ms' ? 0 : 1;
    final exact = _words[text];
    if (exact != null) return exact[i];
    for (final p in _patterns) {
      final match = p.$1.firstMatch(text);
      if (match == null) continue;
      var out = i == 0 ? p.$2 : p.$3;
      for (var g = 1; g <= match.groupCount; g++) {
        out = out.replaceAll('{$g}', match[g]!);
      }
      return out;
    }
    return text;
  }
}

/// Drop-in replacement for Flutter's Text that translates automatically.
class Text extends m.StatelessWidget {
  const Text(this.data, {super.key, this.style, this.textAlign, this.maxLines, this.overflow});
  final String data;
  final m.TextStyle? style;
  final m.TextAlign? textAlign;
  final int? maxLines;
  final m.TextOverflow? overflow;

  @override
  m.Widget build(m.BuildContext context) => m.Text(context.tr(data),
      style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow);
}

final _patterns = <(RegExp, String, String)>[
  (RegExp(r'^Mum journey · Expecting \(Due (.*)\)$'), 'Perjalanan ibu · Hamil (Jangkaan {1})', '妈妈旅程 · 怀孕中（预产期 {1}）'),
  (RegExp(r'^(\d+) baby profile\(s\) linked$'), '{1} profil bayi dipautkan', '已关联 {1} 个宝宝档案'),
  (RegExp(r'^(.*) · Born (.*)$'), '{1} · Lahir {2}', '{1} · 出生于 {2}'),
  (RegExp(r'^Language changed to (.*)$'), 'Bahasa ditukar kepada {1}', '语言已切换为 {1}'),
];

// English: [Malay, Mandarin]
const _words = <String, List<String>>{
  'Dashboard': ['Papan Pemuka', '首页'],
  'Tracker': ['Penjejak', '追踪'],
  'Newborn Care': ['Penjagaan Bayi', '新生儿护理'],
  'Community': ['Komuniti', '社区'],
  'Account': ['Akaun', '账户'],
  'PROFILE & SETTINGS': ['PROFIL & TETAPAN', '个人资料与设置'],
  'Your account': ['Akaun anda', '您的账户'],
  'Loading...': ['Memuatkan...', '加载中...'],
  'Edit': ['Sunting', '编辑'],
  'Add baby': ['Tambah bayi', '添加宝宝'],
  'Optional: add a baby profile when ready': ['Pilihan: tambah profil bayi apabila bersedia', '可选：准备好后添加宝宝档案'],
  'Mum journey · Trying to conceive': ['Perjalanan ibu · Cuba untuk hamil', '妈妈旅程 · 备孕中'],
  'Mum journey · Postpartum & recovery': ['Perjalanan ibu · Selepas bersalin', '妈妈旅程 · 产后恢复'],
  'Settings': ['Tetapan', '设置'],
  'Notifications': ['Pemberitahuan', '通知'],
  'Appointments & community updates': ['Temu janji & berita komuniti', '预约和社区动态'],
  'On': ['Hidup', '开'],
  'Off': ['Mati', '关'],
  'Privacy & data': ['Privasi & data', '隐私与数据'],
  'Sharing, export or delete account': ['Perkongsian, eksport atau padam akaun', '分享、导出或删除账户'],
  'Password & security': ['Kata laluan & keselamatan', '密码与安全'],
  'Change password or manage devices': ['Tukar kata laluan atau urus peranti', '修改密码或管理设备'],
  'Language': ['Bahasa', '语言'],
  'Choose Language': ['Pilih Bahasa', '选择语言'],
  'Help & support': ['Bantuan & sokongan', '帮助与支持'],
  'FAQs, contact us & community rules': ['Soalan lazim, hubungi kami & peraturan komuniti', '常见问题、联系我们和社区规则'],
  'Log out': ['Log keluar', '退出登录'],
  'HiMommy! · Maternal & Newborn Care': ['HiMommy! · Penjagaan Ibu & Bayi', 'HiMommy! · 母婴护理'],
  'Terms of Use · Privacy Policy': ['Terma Penggunaan · Dasar Privasi', '使用条款 · 隐私政策'],
  'Edit Profile': ['Sunting Profil', '编辑资料'],
  'Change profile photo (JPG/PNG only)': ['Tukar foto profil (JPG/PNG sahaja)', '更换头像（仅限 JPG/PNG）'],
  'Full Name': ['Nama Penuh', '姓名'],
  'Email Address': ['Alamat E-mel', '电子邮箱'],
  'Maternal Stage': ['Peringkat Keibuan', '孕育阶段'],
  'Trying to conceive': ['Cuba untuk hamil', '备孕中'],
  'Expecting': ['Hamil', '怀孕中'],
  'Postpartum & recovery': ['Selepas bersalin & pemulihan', '产后恢复'],
  'Estimated Due Date': ['Anggaran Tarikh Bersalin', '预产期'],
  'Save Changes': ['Simpan Perubahan', '保存更改'],
  'Profile & stage updated!': ['Profil & peringkat dikemas kini!', '资料和阶段已更新！'],
  'Update Profile Photo': ['Kemas Kini Foto Profil', '更新头像'],
  'Photos only (JPG, PNG, WEBP). PDF files are not allowed.': ['Foto sahaja (JPG, PNG, WEBP). Fail PDF tidak dibenarkan.', '仅限照片（JPG、PNG、WEBP），不支持 PDF。'],
  'Upload from Gallery': ['Muat naik dari Galeri', '从相册上传'],
  'Choose an existing photo from your device': ['Pilih foto sedia ada daripada peranti', '从设备中选择照片'],
  'Take a Photo': ['Ambil Foto', '拍照'],
  'Use your camera to capture a new photo': ['Guna kamera untuk ambil foto baharu', '使用相机拍摄新照片'],
  'Awesome!': ['Bagus!', '太好了！'],
  'Got it': ['Faham', '知道了'],
  'Change password': ['Tukar kata laluan', '修改密码'],
  'New password': ['Kata laluan baharu', '新密码'],
  'Confirm password': ['Sahkan kata laluan', '确认密码'],
  'Use at least 8 characters and make both match.': ['Guna sekurang-kurangnya 8 aksara dan pastikan sepadan.', '至少 8 个字符，且两次输入须一致。'],
  'Password updated.': ['Kata laluan dikemas kini.', '密码已更新。'],
  'Sign out other devices': ['Log keluar peranti lain', '退出其他设备'],
  'Other devices signed out.': ['Peranti lain telah dilog keluar.', '其他设备已退出。'],
  'Copy my data': ['Salin data saya', '复制我的数据'],
  'Copies your profile and baby details': ['Menyalin maklumat profil dan bayi', '复制您的个人和宝宝资料'],
  'Data copied.': ['Data disalin.', '数据已复制。'],
  'Delete account': ['Padam akaun', '删除账户'],
  'Contact support to delete your account.': ['Hubungi sokongan untuk memadam akaun.', '请联系客服删除账户。'],
  'How do I add a baby?': ['Bagaimana menambah bayi?', '如何添加宝宝？'],
  'Open Account and tap Add baby.': ['Buka Akaun dan tekan Tambah bayi.', '打开账户页面，点击“添加宝宝”。'],
  'How do I change the language?': ['Bagaimana menukar bahasa?', '如何更改语言？'],
  'Open Account and tap Language.': ['Buka Akaun dan tekan Bahasa.', '打开账户页面，点击“语言”。'],
  'Contact us': ['Hubungi kami', '联系我们'],
  'Community rules': ['Peraturan komuniti', '社区规则'],
  'Be kind, protect privacy, and ask a doctor for medical advice.': ['Berbudi bahasa, jaga privasi, dan rujuk doktor untuk nasihat perubatan.', '友善待人，保护隐私，医疗问题请咨询医生。'],
};