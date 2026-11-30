import '../../utils/security_utils.dart';

/// Kumpulan template HTML email transaksional resmi TKA yang dirender di sisi server.
/// Seluruh parameter dinamis di-escape dengan `SecurityUtils.escapeHtml` untuk mencegah XSS/HTML injection.
class EmailTemplates {
  static String buildPasswordResetOtpHtml({
    required String recipientEmail,
    required String otpCode,
    int validMinutes = 15,
  }) {
    final safeEmail = SecurityUtils.escapeHtml(recipientEmail);
    final safeOtp = SecurityUtils.escapeHtml(otpCode);

    return '''
<!DOCTYPE html>
<html lang="id">
<head><meta charset="UTF-8"></head>
<body style="font-family:'Segoe UI',Arial,sans-serif;background-color:#F4F7FB;margin:0;padding:24px;">
  <div style="max-width:520px;margin:0 auto;background:#FFFFFF;border-radius:16px;overflow:hidden;border:1px solid #E2E8F0;">
    <div style="background:linear-gradient(135deg,#0C2D57 0%,#1E4B85 100%);padding:24px;text-align:center;color:#FFFFFF;">
      <div style="font-size:12px;letter-spacing:1.5px;text-transform:uppercase;color:#FFB84D;font-weight:700;">TKA RAIL SECURITY</div>
      <h1 style="margin:8px 0 0;font-size:20px;font-weight:700;">Kode Verifikasi Reset Kata Sandi</h1>
    </div>
    <div style="padding:28px 24px;color:#1E293B;line-height:1.6;">
      <p style="margin-top:0;">Halo <strong>$safeEmail</strong>,</p>
      <p>Kami menerima permintaan untuk mengatur ulang kata sandi akun TKA (Tiket Kereta Api) Anda. Gunakan kode OTP 6 digit berikut pada layar verifikasi aplikasi:</p>
      <div style="margin:24px 0;padding:18px;background:#F8FAFC;border:2px dashed #0C2D57;border-radius:12px;text-align:center;">
        <div style="font-size:32px;font-weight:800;letter-spacing:8px;color:#0C2D57;">$safeOtp</div>
        <div style="margin-top:6px;font-size:12px;color:#64748B;">Berlaku selama $validMinutes menit &bull; Hanya untuk 1 kali penggunaan</div>
      </div>
      <p style="font-size:13px;color:#475569;">Demi keamanan akun Anda, jangan pernah membagikan kode OTP ini kepada siapa pun termasuk pihak yang mengaku sebagai petugas TKA.</p>
    </div>
    <div style="background:#F8FAFC;padding:16px 24px;text-align:center;font-size:12px;color:#94A3B8;border-top:1px solid #E2E8F0;">
      &copy; ${DateTime.now().year} TKA Rail Indonesia &bull; Sistem Keamanan Terpusat
    </div>
  </div>
</body>
</html>
''';
  }

  static String buildGenericTransactionalHtml({
    required String title,
    required String greetingName,
    required String bodyParagraph,
    String? highlightBadge,
  }) {
    final safeTitle = SecurityUtils.escapeHtml(title);
    final safeName = SecurityUtils.escapeHtml(greetingName);
    final safeBody = SecurityUtils.escapeHtml(bodyParagraph);
    final safeBadge =
        highlightBadge != null
            ? SecurityUtils.escapeHtml(highlightBadge)
            : null;

    return '''
<!DOCTYPE html>
<html lang="id">
<head><meta charset="UTF-8"></head>
<body style="font-family:'Segoe UI',Arial,sans-serif;background-color:#F4F7FB;margin:0;padding:24px;">
  <div style="max-width:520px;margin:0 auto;background:#FFFFFF;border-radius:16px;overflow:hidden;border:1px solid #E2E8F0;">
    <div style="background:linear-gradient(135deg,#0C2D57 0%,#1E4B85 100%);padding:24px;text-align:center;color:#FFFFFF;">
      <div style="font-size:12px;letter-spacing:1.5px;text-transform:uppercase;color:#FFB84D;font-weight:700;">TKA RAIL OFFICIAL NOTIFICATION</div>
      <h1 style="margin:8px 0 0;font-size:20px;font-weight:700;">$safeTitle</h1>
    </div>
    <div style="padding:28px 24px;color:#1E293B;line-height:1.6;">
      <p style="margin-top:0;">Halo <strong>$safeName</strong>,</p>
      <p>$safeBody</p>
      ${safeBadge != null ? '<div style="margin:18px 0;padding:12px 16px;background:#F0F9FF;border-left:4px solid #0284C7;border-radius:8px;font-weight:600;color:#0369A1;">$safeBadge</div>' : ''}
    </div>
    <div style="background:#F8FAFC;padding:16px 24px;text-align:center;font-size:12px;color:#94A3B8;border-top:1px solid #E2E8F0;">
      &copy; ${DateTime.now().year} TKA Rail Indonesia
    </div>
  </div>
</body>
</html>
''';
  }
}
