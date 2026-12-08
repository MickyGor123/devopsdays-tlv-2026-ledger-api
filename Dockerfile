# The image is assembled from an ALREADY BUILT tree: dependencies are installed (through Artifactory) by
# the pipeline before `docker build`, so the build-info records the real dependency graph.
ARG BASE_IMAGE=node:22-alpine
FROM ${BASE_IMAGE}
WORKDIR /app
COPY package.json ./
COPY node_modules ./node_modules
COPY src ./src
USER node
EXPOSE 8080
CMD ["node", "src/server.js"]
