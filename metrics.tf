locals {
  service_dims = tomap({
    "ClusterName" = local.cluster_name
    "ServiceName" = aws_ecs_service.this.name
  })

  metrics_mappings = concat(local.base_metrics, local.cap_metrics)

  cap_metrics_defs = lookup(local.capabilities, "metrics", [])
  cap_metrics = [
    for m in local.cap_metrics_defs : {
      name = m.name
      type = m.type
      unit = m.unit

      mappings = {
        for metric_id, mapping in jsondecode(lookup(m, "mappings", "{}")) : metric_id => {
          account_id        = mapping.account_id
          dimensions        = mapping.dimensions
          stat              = lookup(mapping, "stat", null)
          namespace         = lookup(mapping, "namespace", null)
          metric_name       = lookup(mapping, "metric_name", null)
          expression        = lookup(mapping, "expression", null)
          hide_from_results = lookup(mapping, "hide_from_results", null)
        }
      }
    }
  ]

  // Container Insights is a per-cluster setting billed as ~15 custom metrics per service.
  // With it on, chart ECS/ContainerInsights (reserved + utilized in CPU units and MiB).
  // With it off, rebuild the same series from the free AWS/ECS utilization percentages and this task definition's
  // reservation, keeping the metric ids identical so the UI needs no change.
  base_metrics = concat(
    [for m in local.insights_metrics : m if local.container_insights_enabled],
    [for m in local.ecs_metrics : m if !local.container_insights_enabled],
  )

  insights_metrics = [
    {
      name = "app/cpu"
      type = "usage"
      unit = "vCPU"

      mappings = {
        cpu_reserved = {
          account_id  = local.account_id
          stat        = "Average"
          namespace   = "ECS/ContainerInsights"
          metric_name = "CpuReserved"
          dimensions  = local.service_dims
        }
        cpu_average = {
          account_id  = local.account_id
          stat        = "Average"
          namespace   = "ECS/ContainerInsights"
          metric_name = "CpuUtilized"
          dimensions  = local.service_dims
        }
        cpu_min = {
          account_id  = local.account_id
          stat        = "Minimum"
          namespace   = "ECS/ContainerInsights"
          metric_name = "CpuUtilized"
          dimensions  = local.service_dims
        }
        cpu_max = {
          account_id  = local.account_id
          stat        = "Maximum"
          namespace   = "ECS/ContainerInsights"
          metric_name = "CpuUtilized"
          dimensions  = local.service_dims
        }
      }
    },
    {
      name = "app/memory"
      type = "usage"
      unit = "MiB"

      mappings = {
        memory_reserved = {
          account_id  = local.account_id
          stat        = "Average"
          namespace   = "ECS/ContainerInsights"
          metric_name = "MemoryReserved"
          dimensions  = local.service_dims
        }
        memory_average = {
          account_id  = local.account_id
          stat        = "Average"
          namespace   = "ECS/ContainerInsights"
          metric_name = "MemoryUtilized"
          dimensions  = local.service_dims
        }
        memory_min = {
          account_id  = local.account_id
          stat        = "Minimum"
          namespace   = "ECS/ContainerInsights"
          metric_name = "MemoryUtilized"
          dimensions  = local.service_dims
        }
        memory_max = {
          account_id  = local.account_id
          stat        = "Maximum"
          namespace   = "ECS/ContainerInsights"
          metric_name = "MemoryUtilized"
          dimensions  = local.service_dims
        }
      }
    }
  ]

  ecs_metrics = [
    {
      name = "app/cpu"
      type = "usage"
      unit = "vCPU"

      mappings = {
        cpu_pct_avg = {
          account_id        = local.account_id
          stat              = "Average"
          namespace         = "AWS/ECS"
          metric_name       = "CPUUtilization"
          dimensions        = local.service_dims
          hide_from_results = true
        }
        cpu_pct_min = {
          account_id        = local.account_id
          stat              = "Minimum"
          namespace         = "AWS/ECS"
          metric_name       = "CPUUtilization"
          dimensions        = local.service_dims
          hide_from_results = true
        }
        cpu_pct_max = {
          account_id        = local.account_id
          stat              = "Maximum"
          namespace         = "AWS/ECS"
          metric_name       = "CPUUtilization"
          dimensions        = local.service_dims
          hide_from_results = true
        }
        // Flat line on the same timestamps as the data; var.cpu is in CPU units like CpuReserved.
        cpu_reserved = {
          account_id = local.account_id
          dimensions = {}
          expression = "cpu_pct_avg * 0 + ${var.cpu}"
        }
        cpu_average = {
          account_id = local.account_id
          dimensions = {}
          expression = "cpu_pct_avg / 100 * ${var.cpu}"
        }
        cpu_min = {
          account_id = local.account_id
          dimensions = {}
          expression = "cpu_pct_min / 100 * ${var.cpu}"
        }
        cpu_max = {
          account_id = local.account_id
          dimensions = {}
          expression = "cpu_pct_max / 100 * ${var.cpu}"
        }
      }
    },
    {
      name = "app/memory"
      type = "usage"
      unit = "MiB"

      mappings = {
        memory_pct_avg = {
          account_id        = local.account_id
          stat              = "Average"
          namespace         = "AWS/ECS"
          metric_name       = "MemoryUtilization"
          dimensions        = local.service_dims
          hide_from_results = true
        }
        memory_pct_min = {
          account_id        = local.account_id
          stat              = "Minimum"
          namespace         = "AWS/ECS"
          metric_name       = "MemoryUtilization"
          dimensions        = local.service_dims
          hide_from_results = true
        }
        memory_pct_max = {
          account_id        = local.account_id
          stat              = "Maximum"
          namespace         = "AWS/ECS"
          metric_name       = "MemoryUtilization"
          dimensions        = local.service_dims
          hide_from_results = true
        }
        // var.memory is in MiB like MemoryReserved.
        memory_reserved = {
          account_id = local.account_id
          dimensions = {}
          expression = "memory_pct_avg * 0 + ${var.memory}"
        }
        memory_average = {
          account_id = local.account_id
          dimensions = {}
          expression = "memory_pct_avg / 100 * ${var.memory}"
        }
        memory_min = {
          account_id = local.account_id
          dimensions = {}
          expression = "memory_pct_min / 100 * ${var.memory}"
        }
        memory_max = {
          account_id = local.account_id
          dimensions = {}
          expression = "memory_pct_max / 100 * ${var.memory}"
        }
      }
    }
  ]
}
