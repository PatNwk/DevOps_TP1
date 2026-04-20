# MongoDB Blog Docker

## Commandes

### Build et lancement

```bash
docker build -t mongodb-blog:1.0.0 .
docker rm -f blog-container
docker run -d --name blog-container --env-file .env -p 27017:27017 mongodb-blog:1.0.0
./check-status.sh
```

### Verification dans `mongosh`

```bash
docker exec -it blog-container mongosh -u user -p password --authenticationDatabase admin
```

```javascript
use blog_db
db.posts.find().pretty()
```

### Verification utilisateur

```bash
docker exec blog-container whoami
```
