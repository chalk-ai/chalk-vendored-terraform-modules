output "online_store_secret_arn" {
  description = "ARN of the secret containing the DynamoDB online store connection URI"
  value       = aws_secretsmanager_secret.online_store_secret.arn
}
