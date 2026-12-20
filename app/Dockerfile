FROM public.ecr.aws/lambda/nodejs:26@sha256:a6ef9d790f4251cb77ae45e4edfd3ae290cc5772482abc90c18819efc55a64b9

COPY package.json package-lock.json ${LAMBDA_TASK_ROOT}/
RUN --mount=type=cache,target=/root/.npm npm ci --omit=dev

COPY index.js ${LAMBDA_TASK_ROOT}/

CMD [ "index.handler" ]

# Based on this doc: https://docs.aws.amazon.com/lambda/latest/dg/nodejs-image.html
