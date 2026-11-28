resource "cloudflare_zone_settings_override" "shop" {
  zone_id = var.zone_id
  settings {
    ssl              = "flexible"
    always_use_https = "on"
    min_tls_version  = "1.0"
  }
}

resource "cloudflare_zone_settings_override" "api" {
  zone_id = var.api_zone_id
  settings {
    ssl             = "strict"
    min_tls_version = "1.2"
  }
}

resource "cloudflare_page_rule" "shop" {
  zone_id = var.zone_id
  target  = "shop.example.com/*"
  actions {
    cache_level       = "cache_everything"
    edge_cache_ttl    = 86400
    browser_cache_ttl = 0
  }
}

resource "cloudflare_ruleset" "cache" {
  zone_id = var.zone_id
  name    = "cache"
  kind    = "zone"
  phase   = "http_request_cache_settings"
  rules {
    action = "set_cache_settings"
    action_parameters {
      edge_ttl {
        mode    = "override_origin"
        default = 3600
      }
      browser_ttl {
        mode = "respect_origin"
      }
    }
    expression = "starts_with(http.request.uri.path, \"/static/\")"
  }
}

resource "aws_cloudfront_distribution" "shop" {
  enabled = true
  default_cache_behavior {
    viewer_protocol_policy = "allow-all"
    min_ttl                = 60
    default_ttl            = 3600
  }
  ordered_cache_behavior {
    path_pattern           = "/api/*"
    viewer_protocol_policy = "redirect-to-https"
    min_ttl                = 0
  }
  viewer_certificate {
    minimum_protocol_version = "TLSv1"
  }
}

resource "aws_cloudfront_distribution" "assets" {
  enabled = true
  viewer_certificate {
    minimum_protocol_version = "TLSv1.2_2021"
  }
}
