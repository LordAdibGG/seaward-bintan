/**
 * Menyensor nomor e-wallet atau nomor rekening bank untuk tampilan sisi User.
 * Contoh: "081234567890" -> "0812****7890", "1234567890" -> "123****890"
 * Hanya Admin yang diizinkan melihat nomor penuh tanpa sensor.
 */
function maskAccountNumber(rawNumber) {
  if (!rawNumber || typeof rawNumber !== 'string') {
    return '****';
  }
  const clean = rawNumber.trim();
  if (clean.length <= 4) {
    return '*'.repeat(clean.length);
  }
  if (clean.length <= 7) {
    const first = clean.slice(0, 2);
    const last = clean.slice(-2);
    return `${first}${'*'.repeat(clean.length - 4)}${last}`;
  }
  const prefix = clean.slice(0, 4);
  const suffix = clean.slice(-4);
  const maskedMiddle = '*'.repeat(Math.max(4, clean.length - 8));
  return `${prefix}${maskedMiddle}${suffix}`;
}

module.exports = {
  maskAccountNumber,
};
