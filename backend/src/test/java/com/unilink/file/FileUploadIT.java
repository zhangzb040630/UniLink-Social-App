package com.unilink.file;

import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.MvcResult;

import java.nio.file.Files;
import java.nio.file.Path;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.not;
import static org.hamcrest.Matchers.startsWith;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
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
    void rejects_magic_bytes_mismatch() throws Exception {
        String token = registerFresh();
        MockMultipartFile fakeGif = new MockMultipartFile("file", "fake.gif", "image/gif", PNG_BYTES);
        mockMvc.perform(multipart("/api/files/upload").file(fakeGif)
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

    @Test
    void upload_cover_updates_profile_and_user_home_and_rejects_invalid_files() throws Exception {
        String token = registerFresh();
        completeOnboarding(token);

        MockMultipartFile text = new MockMultipartFile("file", "bad.txt", "text/plain", "not-an-image".getBytes());
        mockMvc.perform(multipart("/api/users/me/cover").file(text)
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40000));

        MockMultipartFile fakePng = new MockMultipartFile("file", "fake.png", "image/png", "not-png".getBytes());
        mockMvc.perform(multipart("/api/users/me/cover").file(fakePng)
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40000));

        MockMultipartFile file = new MockMultipartFile("file", "cover.png", "image/png", PNG_BYTES);
        MvcResult uploadRes = mockMvc.perform(multipart("/api/users/me/cover").file(file)
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.profile.coverUrl").value(startsWith("/uploads/profile-cover/")))
                .andReturn();
        var root = objectMapper.readTree(uploadRes.getResponse().getContentAsString());
        long userId = root.path("data").path("id").asLong();
        String coverUrl = root.path("data").path("profile").path("coverUrl").asText();

        mockMvc.perform(get("/api/users/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.profile.coverUrl").value(coverUrl));

        mockMvc.perform(get("/api/users/" + userId).header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.profile.coverUrl").value(coverUrl));
    }

    @Test
    void invalid_scene_returns_400() throws Exception {
        String token = registerFresh();
        MockMultipartFile file = new MockMultipartFile("file", "a.png", "image/png", PNG_BYTES);
        mockMvc.perform(multipart("/api/files/upload").file(file).param("scene", "../../evil")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40000));
    }

    @Test
    void missing_file_part_returns_400() throws Exception {
        String token = registerFresh();
        mockMvc.perform(multipart("/api/files/upload").param("scene", "avatar")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40000));
    }

    @Test
    void uploaded_file_is_served_and_traversal_blocked() throws Exception {
        String token = registerFresh();
        MockMultipartFile file = new MockMultipartFile("file", "a.png", "image/png", PNG_BYTES);
        MvcResult res = mockMvc.perform(multipart("/api/files/upload").file(file).param("scene", "avatar")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        String url = objectMapper.readTree(res.getResponse().getContentAsString())
                .path("data").path("url").asText();

        MvcResult served = mockMvc.perform(get(url))
                .andExpect(status().isOk())
                .andReturn();
        assertThat(served.getResponse().getContentAsByteArray()).isEqualTo(PNG_BYTES);

        mockMvc.perform(get("/uploads/%2e%2e/application.yml"))
                .andExpect(status().is4xxClientError())
                .andExpect(content().string(not(containsString("datasource"))));
    }
}
