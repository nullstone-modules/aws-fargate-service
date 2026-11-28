data "ns_connection" "cluster_namespace" {
  name     = "cluster-namespace"
  contract = "cluster-namespace/aws/ecs:fargate"
}

data "ns_connection" "cluster" {
  name     = "cluster"
  contract = "cluster/aws/ecs:fargate"
  via      = data.ns_connection.cluster_namespace.name
}

locals {
  service_domain        = data.ns_connection.cluster_namespace.outputs.namespace
  service_discovery_id  = data.ns_connection.cluster_namespace.outputs.service_discovery_id
  cluster_arn           = data.ns_connection.cluster_namespace.outputs.cluster_arn
  cluster_name          = data.ns_connection.cluster_namespace.outputs.cluster_name
  deployers_name        = data.ns_connection.cluster_namespace.outputs.deployers_name
  deployers_policy_arn  = try(data.ns_connection.cluster_namespace.outputs.deployers_policy_arn, "")
  use_roles             = local.deployers_policy_arn != ""
  log_retention_in_days = try(data.ns_connection.cluster.outputs.log_retention_in_days, 90)
  // Clusters that predate the output are treated as having Container Insights on (the old hard-coded behavior).
  container_insights_enabled = try(data.ns_connection.cluster.outputs.container_insights_enabled, true)
}
