package com.unilink.recommend.service;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;

public final class RecommendScorer {

    private RecommendScorer() {
    }

    public record UserFeature(
            Long userId,
            List<String> tagNames,
            String school,
            String city,
            String majorOrJob,
            Integer age
    ) {
    }

    public record ScoreResult(int score, String reason) {
    }

    public static ScoreResult score(UserFeature viewer, UserFeature candidate) {
        if (viewer == null || candidate == null) {
            return null;
        }
        List<String> viewerTags = normalizeTags(viewer.tagNames());
        List<String> candidateTags = normalizeTags(candidate.tagNames());

        Set<String> union = new LinkedHashSet<>(viewerTags);
        union.addAll(candidateTags);

        Set<String> viewerSet = new LinkedHashSet<>(viewerTags);
        List<String> common = new ArrayList<>();
        for (String tag : candidateTags) {
            if (viewerSet.contains(tag)) {
                common.add(tag);
            }
        }

        int score = 0;
        if (!union.isEmpty()) {
            score += (int) Math.round(100.0 * common.size() / union.size());
        }
        boolean sameSchool = equalsNonBlank(viewer.school(), candidate.school());
        boolean sameCity = equalsNonBlank(viewer.city(), candidate.city());
        boolean sameJob = equalsNonBlank(viewer.majorOrJob(), candidate.majorOrJob());
        boolean closeAge = viewer.age() != null && candidate.age() != null
                && Math.abs(viewer.age() - candidate.age()) <= 3;

        if (sameSchool) {
            score += 20;
        }
        if (sameCity) {
            score += 10;
        }
        if (sameJob) {
            score += 10;
        }
        if (closeAge) {
            score += 5;
        }

        String reason;
        if (!common.isEmpty()) {
            List<String> top2 = common.subList(0, Math.min(2, common.size()));
            reason = "你们都喜欢 " + String.join("、", top2);
        } else if (sameSchool) {
            reason = "你们都来自 " + viewer.school().strip();
        } else if (sameCity) {
            reason = "你们都在 " + viewer.city().strip();
        } else if (sameJob) {
            reason = "你们都是 " + viewer.majorOrJob().strip();
        } else {
            return null;
        }
        return new ScoreResult(score, reason);
    }

    private static List<String> normalizeTags(List<String> raw) {
        if (raw == null || raw.isEmpty()) {
            return List.of();
        }
        Set<String> seen = new LinkedHashSet<>();
        List<String> result = new ArrayList<>();
        for (String t : raw) {
            if (t == null) {
                continue;
            }
            String s = t.strip();
            if (!s.isEmpty() && seen.add(s.toLowerCase(Locale.ROOT))) {
                result.add(s);
            }
        }
        return result;
    }

    private static boolean equalsNonBlank(String a, String b) {
        if (a == null || b == null) {
            return false;
        }
        String sa = a.strip();
        String sb = b.strip();
        return !sa.isEmpty() && sa.equalsIgnoreCase(sb);
    }
}
