package com.unilink.auth.dto;

import com.unilink.user.dto.MeResponse;

public record AuthResponse(String token, MeResponse user) {
}
