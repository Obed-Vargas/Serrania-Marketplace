const { query, one } = require('../db');
const { escapeLike } = require('../utils/validators');

function buildFilters(filters) {
  const clauses = ["p.status = 1", "p.publication_status = 'Publicado'"];
  const params = [];

  if (filters.q) {
    const like = `%${escapeLike(filters.q)}%`;
    clauses.push('(p.name LIKE ? OR p.description LIKE ? OR ap.workshop_name LIKE ? OR p.materials LIKE ?)');
    params.push(like, like, like, like);
  }
  if (filters.categoryId) {
    clauses.push(`EXISTS (
      SELECT 1 FROM tbd_products_categories pcf
      JOIN tbc_categories cf ON cf.ID = pcf.category_ID
      WHERE pcf.product_ID = p.ID AND pcf.status = 1
        AND (pcf.category_ID = ? OR cf.sup_id_category = ?)
    )`);
    params.push(filters.categoryId, filters.categoryId);
  }
  if (filters.regionId) {
    clauses.push('ap.region_ID = ?');
    params.push(filters.regionId);
  }
  if (filters.artisanId) {
    clauses.push('p.artisan_ID = ?');
    params.push(filters.artisanId);
  }
  if (filters.minPrice !== null && filters.minPrice !== undefined) {
    clauses.push('p.price >= ?');
    params.push(filters.minPrice);
  }
  if (filters.maxPrice !== null && filters.maxPrice !== undefined) {
    clauses.push('p.price <= ?');
    params.push(filters.maxPrice);
  }
  return { clauses, params };
}

function orderBy(sort) {
  switch (sort) {
    case 'price_asc': return 'p.price ASC, p.ID DESC';
    case 'price_desc': return 'p.price DESC, p.ID DESC';
    case 'name': return 'p.name ASC';
    case 'popular': return 'ventas DESC, p.ID DESC';
    default: return 'p.creation_date DESC, p.ID DESC';
  }
}

async function listProducts(filters = {}) {
  const { clauses, params } = buildFilters(filters);
  const sort = orderBy(filters.sort);
  const limit = Number(filters.limit || 12);
  const offset = Number(filters.offset || 0);

  const rows = await query(
    `SELECT p.ID, p.name, p.description, p.price, p.stock, p.weight_kg, p.materials, p.publication_status,
            p.dimensions_cm, p.creation_date,
            ap.ID AS artisan_ID, ap.workshop_name, ap.verified + 0 AS verified,
            r.name AS region_name,
            pr.first_name AS artisan_first_name, pr.last_name AS artisan_last_name,
            (SELECT image_url FROM tb_product_images i WHERE i.product_ID = p.ID AND i.status = 1
              ORDER BY i.is_main DESC, i.sort_order ASC LIMIT 1) AS image_url,
            (SELECT GROUP_CONCAT(DISTINCT c.name ORDER BY c.name SEPARATOR '|')
              FROM tbd_products_categories pc JOIN tbc_categories c ON c.ID = pc.category_ID
              WHERE pc.product_ID = p.ID AND pc.status = 1) AS category_names,
            (SELECT COALESCE(SUM(oi.quantity), 0) FROM tbd_order_items oi WHERE oi.product_ID = p.ID AND oi.status = 1) AS ventas
     FROM tb_products p
     JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID AND ap.status = 1
     JOIN tb_users au ON au.ID = ap.user_ID AND au.status = 1
     LEFT JOIN tb_people pr ON pr.user_ID = ap.user_ID
     JOIN tbc_regions r ON r.ID = ap.region_ID
     WHERE ${clauses.join(' AND ')}
     ORDER BY ${sort}
     LIMIT ${limit} OFFSET ${offset}`,
    params
  );

  const totalRow = await one(
    `SELECT COUNT(*) AS total
     FROM tb_products p
     JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID AND ap.status = 1
     JOIN tb_users au ON au.ID = ap.user_ID AND au.status = 1
     WHERE ${clauses.join(' AND ')}`,
    params
  );

  return { rows, total: Number(totalRow?.total || 0) };
}

async function getProduct(id) {
  const product = await one(
    `SELECT p.*, ap.ID AS artisan_ID, ap.workshop_name, ap.biography, ap.cultural_story,
            ap.profile_photo_url, ap.verified + 0 AS verified, ap.region_ID,
            r.name AS region_name, r.state,
            u.email AS artisan_email,
            pr.first_name AS artisan_first_name, pr.last_name AS artisan_last_name, pr.second_last_name,
            ac.qr_code, ac.creator_story, ac.collective_property_notice, ac.issue_date,
            ct.name AS technique_name, ct.description AS technique_description, ct.main_material
     FROM tb_products p
     JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
     JOIN tbc_regions r ON r.ID = ap.region_ID
     JOIN tb_users u ON u.ID = ap.user_ID
     LEFT JOIN tb_people pr ON pr.user_ID = ap.user_ID
     LEFT JOIN tb_authenticity_certificates ac ON ac.product_ID = p.ID AND ac.status = 1
     LEFT JOIN tbc_craft_techniques ct ON ct.ID = ac.technique_ID
     WHERE p.ID = ? AND p.status = 1`,
    [Number(id)]
  );
  if (!product) return null;

  const [images, categories, related] = await Promise.all([
    query(
      `SELECT ID, image_url, alt_text, is_main + 0 AS is_main, sort_order
       FROM tb_product_images WHERE product_ID = ? AND status = 1 ORDER BY is_main DESC, sort_order ASC`,
      [product.ID]
    ),
    query(
      `SELECT c.ID, c.name FROM tbd_products_categories pc
       JOIN tbc_categories c ON c.ID = pc.category_ID
       WHERE pc.product_ID = ? AND pc.status = 1 ORDER BY c.name`,
      [product.ID]
    ),
    query(
      `SELECT DISTINCT p.ID, p.name, p.price,
              (SELECT image_url FROM tb_product_images i WHERE i.product_ID = p.ID AND i.status = 1
               ORDER BY i.is_main DESC, i.sort_order ASC LIMIT 1) AS image_url,
              ap.workshop_name
       FROM tb_products p
       JOIN tbd_products_categories pc ON pc.product_ID = p.ID
       JOIN tbd_products_categories mine ON mine.category_ID = pc.category_ID AND mine.product_ID = ?
       JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
       WHERE p.ID <> ? AND p.status = 1 AND p.publication_status = 'Publicado' AND p.stock > 0
       LIMIT 4`,
      [product.ID, product.ID]
    )
  ]);

  return { ...product, images, categories, related };
}

async function listCategories() {
  return query(
    `SELECT c.ID, c.name, c.description, c.sup_id_category,
            (SELECT COUNT(DISTINCT p.ID) FROM tbd_products_categories pc
             JOIN tb_products p ON p.ID = pc.product_ID
             WHERE pc.category_ID = c.ID AND pc.status = 1 AND p.status = 1 AND p.publication_status = 'Publicado') AS total
     FROM tbc_categories c
     WHERE c.status = 1
     ORDER BY c.sup_id_category IS NOT NULL, c.name`
  );
}

async function listRegions() {
  return query(
    `SELECT r.ID, r.name, r.state, r.region_type, r.is_collection_hub + 0 AS is_collection_hub,
            (SELECT COUNT(DISTINCT p.ID) FROM tb_artisan_profiles ap
             JOIN tb_products p ON p.artisan_ID = ap.ID
             WHERE ap.region_ID = r.ID AND ap.status = 1 AND p.status = 1 AND p.publication_status = 'Publicado') AS total
     FROM tbc_regions r
     WHERE r.status = 1
     ORDER BY total DESC, r.name`
  );
}

async function listTechniques() {
  return query('SELECT ID, name, main_material FROM tbc_craft_techniques WHERE status = 1 ORDER BY name');
}

async function homeData() {
  const [featured, categories, artisans, stats] = await Promise.all([
    listProducts({ limit: 8, sort: 'recent' }),
    listCategories(),
    query(
      `SELECT ap.ID, ap.workshop_name, ap.biography, ap.profile_photo_url, ap.verified + 0 AS verified,
              r.name AS region_name, pr.first_name, pr.last_name,
              COUNT(p.ID) AS total_products,
              (SELECT image_url FROM tb_product_images i JOIN tb_products pp ON pp.ID = i.product_ID
               WHERE pp.artisan_ID = ap.ID AND i.status = 1 ORDER BY i.is_main DESC LIMIT 1) AS cover_image
       FROM tb_artisan_profiles ap
       JOIN tbc_regions r ON r.ID = ap.region_ID
       LEFT JOIN tb_people pr ON pr.user_ID = ap.user_ID
       LEFT JOIN tb_products p ON p.artisan_ID = ap.ID AND p.status = 1 AND p.publication_status = 'Publicado'
       WHERE ap.status = 1 AND ap.verified = 1
       GROUP BY ap.ID
       ORDER BY total_products DESC
       LIMIT 4`
    ),
    one(
      `SELECT
        (SELECT COUNT(*) FROM tb_products WHERE status = 1 AND publication_status = 'Publicado') AS products,
        (SELECT COUNT(*) FROM tb_artisan_profiles WHERE status = 1) AS artisans,
        (SELECT COUNT(*) FROM tbc_regions WHERE status = 1 AND region_type IN ('Municipio','Comunidad')) AS regions,
        (SELECT COUNT(*) FROM tb_authenticity_certificates WHERE status = 1) AS certificates`
    )
  ]);
  return { featured: featured.rows, categories, artisans, stats };
}

async function listArtisans() {
  return query(
    `SELECT ap.ID, ap.workshop_name, ap.biography, ap.profile_photo_url, ap.verified + 0 AS verified,
            r.name AS region_name, pr.first_name, pr.last_name,
            COUNT(p.ID) AS total_products,
            (SELECT image_url FROM tb_product_images i JOIN tb_products pp ON pp.ID = i.product_ID
             WHERE pp.artisan_ID = ap.ID AND i.status = 1
             ORDER BY i.is_main DESC, i.sort_order ASC LIMIT 1) AS cover_image
     FROM tb_artisan_profiles ap
     JOIN tbc_regions r ON r.ID = ap.region_ID
     LEFT JOIN tb_people pr ON pr.user_ID = ap.user_ID
     LEFT JOIN tb_products p ON p.artisan_ID = ap.ID AND p.status = 1 AND p.publication_status = 'Publicado'
     JOIN tb_users u ON u.ID = ap.user_ID AND u.status = 1
     WHERE ap.status = 1
     GROUP BY ap.ID
     ORDER BY ap.verified DESC, total_products DESC, ap.ID ASC`
  );
}

async function getArtisan(id) {
  const artisan = await one(
    `SELECT ap.*, ap.verified + 0 AS verified, r.name AS region_name, r.state,
            pr.first_name, pr.last_name, pr.second_last_name, pr.phone,
            (SELECT COUNT(*) FROM tb_products p WHERE p.artisan_ID = ap.ID AND p.status = 1 AND p.publication_status = 'Publicado') AS total_products
     FROM tb_artisan_profiles ap
     JOIN tbc_regions r ON r.ID = ap.region_ID
     LEFT JOIN tb_people pr ON pr.user_ID = ap.user_ID
     WHERE ap.ID = ? AND ap.status = 1
       AND EXISTS (SELECT 1 FROM tb_users u WHERE u.ID = ap.user_ID AND u.status = 1)`,
    [Number(id)]
  );
  if (!artisan) return null;
  const products = await listProducts({ artisanId: artisan.ID, limit: 48 });
  return { artisan, products: products.rows };
}

async function getCertificate(code) {
  return one(
    `SELECT ac.*, p.ID AS product_ID, p.name AS product_name, p.price, p.description,
            ap.ID AS artisan_ID, ap.workshop_name, ap.biography, ap.cultural_story, ap.profile_photo_url,
            r.name AS region_name, r.state,
            pr.first_name, pr.last_name, pr.second_last_name,
            ct.name AS technique_name, ct.description AS technique_description, ct.main_material,
            (SELECT image_url FROM tb_product_images i WHERE i.product_ID = p.ID AND i.status = 1
              ORDER BY i.is_main DESC LIMIT 1) AS image_url
     FROM tb_authenticity_certificates ac
     JOIN tb_products p ON p.ID = ac.product_ID
     JOIN tb_artisan_profiles ap ON ap.ID = p.artisan_ID
     JOIN tbc_regions r ON r.ID = ap.region_ID
     LEFT JOIN tb_people pr ON pr.user_ID = ap.user_ID
     JOIN tbc_craft_techniques ct ON ct.ID = ac.technique_ID
     WHERE ac.qr_code = ? AND ac.status = 1 AND p.status = 1`,
    [String(code)]
  );
}

module.exports = {
  listProducts, getProduct, listCategories, listRegions, listTechniques,
  homeData, listArtisans, getArtisan, getCertificate
};
