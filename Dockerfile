FROM mongodb/mongodb-community-server:8.0.20-ubi9-slim

COPY --chown=mongod:mongod init.js /docker-entrypoint-initdb.d/init.js

EXPOSE 27017

USER mongod
