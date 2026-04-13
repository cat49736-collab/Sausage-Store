# build
FROM node:16.20.0-alpine3.18 as builder
WORKDIR /usr/src/app

COPY package*.json ./
RUN npm ci

COPY . .
RUN npm run build

FROM nginxproxy/nginx-proxy:1.5

COPY nginx.tmpl /app/nginx.tmpl
COPY --from=builder /usr/src/app/dist/frontend /usr/share/nginx/html/
 
EXPOSE 80
