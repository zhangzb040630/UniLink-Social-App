package com.unilink;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.concurrent.atomic.AtomicLong;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@Import(TestFlywayConfig.class)
public abstract class AbstractIntegrationTest {

    @Autowired
    protected MockMvc mockMvc;

    @Autowired
    protected ObjectMapper objectMapper;

    @Autowired
    private StringRedisTemplate stringRedisTemplate;

    @BeforeEach
    void flushRedis() {
        stringRedisTemplate.getConnectionFactory().getConnection().serverCommands().flushDb();
    }

    private static final AtomicLong SEQ = new AtomicLong(System.currentTimeMillis() % 100_000L);

    protected static String uniqueUsername() {
        return "u" + SEQ.incrementAndGet();
    }

    protected static String uniquePhone() {
        return "13" + String.format("%09d", SEQ.incrementAndGet() % 1_000_000_000L);
    }

    protected String registerAndGetToken(String username, String password, String phone) throws Exception {
        String body = objectMapper.writeValueAsString(Map.of(
                "username", username, "password", password, "phone", phone));
        MvcResult res = mockMvc.perform(org.springframework.test.web.servlet.request.MockMvcRequestBuilders
                        .post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString())
                .path("data").path("token").asText();
    }

    protected String registerFresh() throws Exception {
        return registerAndGetToken(uniqueUsername(), "Passw0rd1", uniquePhone());
    }

    protected void completeOnboarding(String token) throws Exception {
        MvcResult tagsRes = mockMvc.perform(get("/api/tags")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode tags = objectMapper.readTree(tagsRes.getResponse().getContentAsString()).path("data");
        List<Long> ids = new ArrayList<>();
        for (JsonNode tag : tags) {
            if (tag.path("isPreset").asBoolean()) {
                ids.add(tag.path("id").asLong());
            }
            if (ids.size() == 3) {
                break;
            }
        }
        String body = objectMapper.writeValueAsString(Map.of(
                "tagIds", ids, "customTags", List.of(), "currentStatus", "找搭子中"));
        mockMvc.perform(put("/api/users/me/onboarding")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk());
    }
}
