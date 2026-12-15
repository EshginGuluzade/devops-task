FROM public.ecr.aws/lambda/nodejs:26@sha256:70d8b52606ea2b137d564c3d458409627e0efc4c512b8d916513040aae067c7f

COPY package.json package-lock.json ${LAMBDA_TASK_ROOT}/
RUN --mount=type=cache,target=/root/.npm npm ci --omit=dev

COPY index.js ${LAMBDA_TASK_ROOT}/

CMD [ "index.handler" ]

# Based on this doc: https://docs.aws.amazon.com/lambda/latest/dg/nodejs-image.html
