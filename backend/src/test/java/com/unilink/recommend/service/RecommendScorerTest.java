package com.unilink.recommend.service;

import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;

class RecommendScorerTest {

    @Test
    void computes_jaccard_and_all_bonuses_with_common_tags_reason() {
        var viewer = new RecommendScorer.UserFeature(1L, List.of("音乐", "摄影", "夜跑"), "浙江大学", "杭州", "计算机", 22);
        var candidate = new RecommendScorer.UserFeature(2L, List.of("摄影", "夜跑", "桌游"), "浙江大学", "杭州", "计算机", 24);

        var res = RecommendScorer.score(viewer, candidate);
        assertNotNull(res);
        // Jaccard = 2/4 = 50; +20 school +10 city +10 job +5 age = 95
        assertEquals(95, res.score());
        assertEquals("你们都喜欢 摄影、夜跑", res.reason());
    }

    @Test
    void reason_priority_falls_back_school_then_city_then_job() {
        var viewer = new RecommendScorer.UserFeature(1L, List.of("音乐"), "浙江大学", "杭州", "工程师", 25);

        var sameSchool = new RecommendScorer.UserFeature(2L, List.of("篮球"), "浙江大学", "杭州", "工程师", 30);
        assertEquals("你们都来自 浙江大学", RecommendScorer.score(viewer, sameSchool).reason());
        assertEquals(40, RecommendScorer.score(viewer, sameSchool).score());

        var sameCity = new RecommendScorer.UserFeature(3L, List.of("篮球"), "复旦大学", "杭州", "工程师", 30);
        assertEquals("你们都在 杭州", RecommendScorer.score(viewer, sameCity).reason());
        assertEquals(20, RecommendScorer.score(viewer, sameCity).score());

        var sameJob = new RecommendScorer.UserFeature(4L, List.of("篮球"), "复旦大学", "上海", "工程师", 30);
        assertEquals("你们都是 工程师", RecommendScorer.score(viewer, sameJob).reason());
        assertEquals(10, RecommendScorer.score(viewer, sameJob).score());
    }

    @Test
    void age_only_match_without_reason_is_filtered_out() {
        var viewer = new RecommendScorer.UserFeature(1L, List.of("音乐"), "浙江大学", "杭州", "学生", 22);
        var candidate = new RecommendScorer.UserFeature(2L, List.of("健身"), "北京大学", "北京", "设计师", 23);

        assertNull(RecommendScorer.score(viewer, candidate));
    }
}
