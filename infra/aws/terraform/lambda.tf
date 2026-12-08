# Run ../scripts/build-lambda.sh before terraform apply (packages Pillow + handler).

resource "aws_lambda_function" "image_processor" {
  function_name = "${local.name_prefix}-image-processor"
  role          = aws_iam_role.lambda_image_processor.arn
  handler       = "handler.lambda_handler"
  runtime       = "python3.12"
  timeout       = 30
  memory_size   = 512

  filename         = "${path.module}/../.build/image-processor.zip"
  source_code_hash = filebase64sha256("${path.module}/../.build/image-processor.zip")

  environment {
    variables = {
      BUCKET_NAME    = aws_s3_bucket.assets.id
      THUMB_MAX_SIDE = "512"
      THUMB_PREFIX   = "thumbnails/"
    }
  }

  depends_on = [aws_cloudwatch_log_group.lambda_image_processor]
}

resource "aws_cloudwatch_log_group" "lambda_image_processor" {
  name              = "/aws/lambda/${local.name_prefix}-image-processor"
  retention_in_days = 7
}

resource "aws_lambda_permission" "allow_s3_invoke" {
  statement_id  = "AllowS3Invoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.image_processor.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.assets.arn
}