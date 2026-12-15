const express = require('express');
const router = express.Router();
const QRCode = require('qrcode');
const { asyncHandler } = require('./../utils/http');
const { text } = require('./../utils/validators');
const catalog = require('./../services/catalogService');
const env = require('./../config/env');

router.get('/autenticidad/:code', asyncHandler(async (req, res) => {
  const code = text(req.params.code, 64);
  const certificate = code ? await catalog.getCertificate(code) : null;
  if (!certificate) {
    return res.status(404).render('public/verify', {
      title: 'Certificado no encontrado',
      error: 'No encontramos una pieza con ese código. Verifica que lo escribiste completo.',
      code
    });
  }
  const verifyUrl = `${env.baseUrl}/autenticidad/${encodeURIComponent(certificate.qr_code)}`;
  const qrDataUrl = await QRCode.toDataURL(verifyUrl, {
    width: 320,
    margin: 1,
    color: { dark: '#0f3d2e', light: '#ffffff' }
  });
  res.render('public/authenticity', {
    title: 'Pieza auténtica verificada',
    certificate,
    qrDataUrl,
    verifyUrl
  });
}));

router.post('/autenticidad', (req, res) => {
  const code = text(req.body.code, 64).toUpperCase();
  if (!code) return res.redirect('/autenticidad');
  res.redirect(`/autenticidad/${encodeURIComponent(code)}`);
});

module.exports = router;
