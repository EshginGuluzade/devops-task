FROM public.ecr.aws/lambda/nodejs:26

# Copy function code
COPY index.js ${LAMBDA_TASK_ROOT}
  
# Set the CMD to your handler (could also be done as a parameter override outside of the Dockerfile)
CMD [ "index.handler" ]

# Based on this doc: https://docs.aws.amazon.com/lambda/latest/dg/nodejs-image.html