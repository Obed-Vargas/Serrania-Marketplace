function text(value, max = 255) {
  if (value === null || value === undefined) return '';
  return String(value)
    .replace(/[\u0000-\u001f\u007f]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, max);
}

function multiline(value, max = 4000) {
  if (value === null || value === undefined) return '';
  return String(value)
    .replace(/\r\n/g, '\n')
    .replace(/[\u0000-\u0008\u000b\u000c\u000e-\u001f\u007f]/g, '')
    .trim()
    .slice(0, max);
}

function isEmail(value) {
  return /^[^\s@]+@[^\s@]+\.[a-zA-Z]{2,}$/.test(String(value || '').trim()) &&
    String(value).length <= 100;
}

function passwordIssues(password) {
  const value = String(password || '');
  const issues = [];
  if (value.length < 10) issues.push('al menos 10 caracteres');
  if (!/[A-ZÁÉÍÓÚÑ]/.test(value)) issues.push('una mayúscula');
  if (!/[a-záéíóúñ]/.test(value)) issues.push('una minúscula');
  if (!/\d/.test(value)) issues.push('un número');
  if (!/[^A-Za-z0-9ÁÉÍÓÚÑáéíóúñ]/.test(value)) issues.push('un símbolo');
  return issues;
}

function strongPassword(password) {
  return passwordIssues(password).length === 0;
}

function toInt(value, fallback = null, min = null, max = null) {
  const n = Number.parseInt(value, 10);
  if (!Number.isFinite(n)) return fallback;
  if (min !== null && n < min) return fallback;
  if (max !== null && n > max) return fallback;
  return n;
}

function toDecimal(value, fallback = null, min = null, max = null) {
  const normalized = String(value ?? '').replace(',', '.').replace(/[^0-9.-]/g, '');
  const n = Number.parseFloat(normalized);
  if (!Number.isFinite(n)) return fallback;
  const rounded = Math.round(n * 100) / 100;
  if (min !== null && rounded < min) return fallback;
  if (max !== null && rounded > max) return fallback;
  return rounded;
}

function normalizeEmail(value) {
  return String(value || '').trim().toLowerCase().slice(0, 100);
}

function normalizeNick(value) {
  return String(value || '')
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9._-]/g, '')
    .slice(0, 50);
}

function escapeLike(value) {
  return String(value || '').replace(/[\\%_]/g, (m) => `\\${m}`);
}

function validateRegistration(body, role) {
  const errors = [];
  const data = {
    nick: normalizeNick(body.nick),
    email: normalizeEmail(body.email),
    password: String(body.password || ''),
    firstName: text(body.firstName, 80),
    lastName: text(body.lastName, 80),
    secondLastName: text(body.secondLastName, 80),
    phone: text(body.phone, 20),
    role
  };

  if (!isEmail(data.email)) errors.push('Escribe un correo electrónico válido.');
  if (data.nick.length < 3) errors.push('El apodo debe tener al menos 3 caracteres (letras, números, punto o guion).');
  if (!strongPassword(data.password)) {
    errors.push(`La contraseña debe incluir ${passwordIssues(data.password).join(', ')}.`);
  }
  if (String(body.passwordConfirm || '') !== data.password) errors.push('Las contraseñas no coinciden.');
  if (data.firstName.length < 2) errors.push('Escribe tu nombre.');
  if (data.lastName.length < 2) errors.push('Escribe tu apellido.');
  if (data.phone && !/^[0-9+\-\s()]{7,20}$/.test(data.phone)) errors.push('El teléfono no tiene un formato válido.');

  if (role === 'Artesano') {
    data.workshopName = text(body.workshopName, 150);
    data.biography = multiline(body.biography, 2000);
    data.culturalStory = multiline(body.culturalStory, 4000);
    data.regionId = toInt(body.regionId, null, 1, 999999);
    data.payoutMethod = ['Transferencia SPEI', 'Retiro en efectivo', 'OXXO'].includes(body.payoutMethod)
      ? body.payoutMethod : 'Transferencia SPEI';
    data.payoutAccount = text(body.payoutAccount, 30);
    if (data.workshopName.length < 3) errors.push('Escribe el nombre de tu taller.');
    if (!data.regionId) errors.push('Selecciona la región de tu taller.');
    if (data.biography.length < 20) errors.push('Cuéntanos un poco más de tu trabajo (mínimo 20 caracteres).');
  }

  return { data, errors };
}

function validateProduct(body) {
  const errors = [];
  const data = {
    name: text(body.name, 150),
    description: multiline(body.description, 3000),
    price: toDecimal(body.price, null, 1, 9999999),
    stock: toInt(body.stock, null, 0, 1000000),
    weight: toDecimal(body.weight, 0.5, 0.001, 999),
    dimensions: text(body.dimensions, 40),
    materials: text(body.materials, 255),
    status: ['Borrador', 'Publicado', 'Pausado'].includes(body.publicationStatus) ? body.publicationStatus : 'Borrador',
    categoryIds: Array.isArray(body.categoryIds) ? body.categoryIds : [body.categoryIds],
    techniqueId: toInt(body.techniqueId, null, 1, 999999),
    imageUrl: text(body.imageUrl, 500)
  };
  data.categoryIds = data.categoryIds.map((id) => toInt(id, null, 1, 999999)).filter(Boolean).slice(0, 4);

  if (data.name.length < 3) errors.push('El nombre del producto es obligatorio.');
  if (data.description.length < 20) errors.push('La descripción debe tener al menos 20 caracteres.');
  if (data.price === null) errors.push('El precio debe ser mayor a cero.');
  if (data.stock === null) errors.push('El stock debe ser un número entero mayor o igual a cero.');
  if (data.weight === null) errors.push('El peso debe ser mayor a cero.');
  if (!data.categoryIds.length) errors.push('Selecciona al menos una categoría.');
  if (data.imageUrl && !/^\/[A-Za-z0-9/_.-]+$/.test(data.imageUrl) && !/^https:\/\//.test(data.imageUrl)) {
    errors.push('La URL de imagen no es válida.');
  }
  return { data, errors };
}

function validateAddress(body, regionIds = []) {
  const errors = [];
  const data = {
    regionId: toInt(body.regionId, null, 1, 999999),
    addressType: ['Envío', 'Facturación', 'Taller/Recolección'].includes(body.addressType) ? body.addressType : 'Envío',
    street: text(body.street, 150),
    extNumber: text(body.extNumber, 20),
    intNumber: text(body.intNumber, 20),
    neighborhood: text(body.neighborhood, 120),
    postalCode: text(body.postalCode, 10),
    referenceNotes: multiline(body.referenceNotes, 500),
    isDefault: body.isDefault === 'on' || body.isDefault === '1'
  };
  if (!data.regionId || (regionIds.length && !regionIds.includes(data.regionId))) errors.push('Selecciona una región válida.');
  if (data.street.length < 3) errors.push('Escribe la calle.');
  if (!data.extNumber) errors.push('Escribe el número exterior.');
  if (data.neighborhood.length < 2) errors.push('Escribe la colonia o barrio.');
  if (!/^\d{4,6}$/.test(data.postalCode)) errors.push('El código postal debe tener 4 a 6 dígitos.');
  return { data, errors };
}

module.exports = {
  text,
  multiline,
  isEmail,
  passwordIssues,
  strongPassword,
  toInt,
  toDecimal,
  normalizeEmail,
  normalizeNick,
  escapeLike,
  validateRegistration,
  validateProduct,
  validateAddress
};
