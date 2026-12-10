const dbName = "serrania_marketplace";
const apiUser = "api_serrania";
const apiPassword = "CAMBIA_ESTA_PASSWORD";

const targetDb = db.getSiblingDB(dbName);

if (!targetDb.getUser(apiUser)) {
  targetDb.createUser({
    user: apiUser,
    pwd: apiPassword,
    roles: [{ role: "readWrite", db: dbName }]
  });
}
