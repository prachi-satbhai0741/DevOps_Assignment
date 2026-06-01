output "gateway_public_ip" {
  value       = module.api_gateway.internal_ip
  description = "Hit this IP with curl to test the API"
}
