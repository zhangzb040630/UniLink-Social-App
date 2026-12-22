package com.unilink.file;

import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.MvcResult;

import java.nio.file.Files;
import java.nio.file.Path;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.startsWith;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class FileUploadIT extends AbstractIntegrationTest {

    @Value("${unilink.upload.dir}")
    String uploadDir;

    private static final byte[] PNG_BYTES = new byte[]{(byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A};

    @Test
    void upload_png_returns_url_and_writes_file() throws Exception {
        String token = registerFresh();
        MockMultipartFile file = new MockMultipartFile("file", "a.png", "image/png", PNG_BYTES);
        MvcResult res = mockMvc.perform(multipart("/api/files/upload").file(file).param("scene", "avatar")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.url").value(startsWith("/uploads/avatar/")))
                .andReturn();
        String url = objectMapper.readTree(res.getResponse().getContentAsString())
                .path("data").path("url").asText();
        Path stored = Path.of(uploadDir).resolve(url.substring("/uploads/".length()));
        assertThat(Files.exists(stored)).isTrue();
    }

    @Test
    void rejects_non_image_and_extension_mismatch() throws Exception {
        String token = registerFresh();
        MockMultipartFile text = new MockMultipartFile("file", "a.txt", "text/plain", "hi".getBytes());
        mockMvc.perform(multipart("/api/files/upload").file(text)
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40000));

        MockMultipartFile mismatch = new MockMultipartFile("file", "a.exe", "image/png", PNG_BYTES);
        mockMvc.perform(multipart("/api/files/upload").file(mismatch)
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40000));
    }

    @Test
    void upload_avatar_updates_profile() throws Exception {
        String token = registerFresh();
        MockMultipartFile file = new MockMultipartFile("file", "me.png", "image/png", PNG_BYTES);
        mockMvc.perform(multipart("/api/users/me/avatar").file(file)
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.profile.avatarUrl").value(startsWith("/uploads/avatar/")));

        mockMvc.perform(get("/api/users/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.profile.avatarUrl").value(startsWith("/uploads/avatar/")));
    }
}
