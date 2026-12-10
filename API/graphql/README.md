# Servicio GraphQL - E-Commerce NoSQL (Unidad 2)

API GraphQL desplegada con Node.js, Apollo Server v4 (@apollo/server) y el driver oficial de MongoDB, conectada a ecommerce_nosql.

## 1. Despliegue y Endpoints
- Contenedor: jorge_u2_graphql
- Puerto interno: 4000
- Puerto externo publicado: 40461 (http://5.183.9.45:40461/)
- Variable de entorno: MONGO_URI (configurada en .env)

## 2. Esquema GraphQL
- type Review { _id: ID, product_id: Int, user_id: Int, rating: Int, comment: String }
- type Query { getReviewsByProduct(product_id: Int!, limit: Int = 5): [Review] }
- type Mutation { addReview(product_id: Int!, user_id: Int!, rating: Int!, comment: String!): Review }

## 3. Ejemplos de Operaciones Remotas
- Query paginada:
  curl -X POST http://5.183.9.45:40461/ -H "Content-Type: application/json" -d '{"query":"query { getReviewsByProduct(product_id: 101, limit: 5) { _id product_id user_id rating comment } }"}'
- Mutation con auditoria en col_logs:
  curl -X POST http://5.183.9.45:40461/ -H "Content-Type: application/json" -d '{"query":"mutation { addReview(product_id: 101, user_id: 1, rating: 5, comment: \"Excelente producto\") { _id product_id user_id rating comment } }"}'
