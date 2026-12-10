const { ApolloServer } = require('@apollo/server');
const { startStandaloneServer } = require('@apollo/server/standalone');
const { MongoClient } = require('mongodb');

const uri = process.env.MONGO_URI;
const client = new MongoClient(uri);

const typeDefs = `#hgraphql
  type Review {
    _id: ID
    product_id: Int
    user_id: Int
    rating: Int
    comment: String
  }

  type Query {
    getReviewsByProduct(product_id: Int!, limit: Int = 5): [Review]
  }

  type Mutation {
    addReview(product_id: Int!, user_id: Int!, rating: Int!, comment: String!): Review
  }
`;

const resolvers = {
  Query: {
    getReviewsByProduct: async (_, { product_id, limit }) => {
      const db = client.db('ecommerce_nosql');
      return await db.collection('col_products_reviews')
        .find({ product_id })
        .limit(limit)
        .toArray();
    }
  },
  Mutation: {
    addReview: async (_, { product_id, user_id, rating, comment }, context) => {
      const db = client.db('ecommerce_nosql');
      const newReview = { product_id, user_id, rating, comment, created_at: new Date() };
      const result = await db.collection('col_products_reviews').insertOne(newReview);

      await db.collection('col_logs').insertOne({
        fecha_hora: new Date(),
        operacion: 'CREATE',
        usuario: 'graphql_service',
        rol: 'buyer',
        ip: context.ip || 'remote_client',
        coleccion: 'col_products_reviews',
        documento_id: result.insertedId,
        descripcion: 'Inserción de reseña vía GraphQL',
        estado: 'SUCCESS',
        datos_nuevos: newReview
      });

      return { _id: result.insertedId, ...newReview };
    }
  }
};

async function start() {
  await client.connect();
  const server = new ApolloServer({ typeDefs, resolvers });
  const { url } = await startStandaloneServer(server, {
    listen: { port: 4000 },
    context: async ({ req }) => ({ ip: req.socket.remoteAddress })
  });
  console.log(`GraphQL listo en ${url}`);
}

start();
