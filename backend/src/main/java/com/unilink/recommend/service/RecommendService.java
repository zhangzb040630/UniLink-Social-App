package com.unilink.recommend.service;

import com.unilink.recommend.dto.RecommendItem;
import com.unilink.recommend.dto.RecommendResponse;
import com.unilink.user.dto.TagDto;
import com.unilink.user.dto.UserCard;
import com.unilink.user.service.UserCardAssembler;
import com.unilink.user.service.UserQueryService;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;

@Service
public class RecommendService {

    private static final int MAX_RESULTS = 20;
    private static final int MIN_TAGS_HINT_THRESHOLD = 3;
    private static final int CARD_TAG_LIMIT = 3;

    private final UserQueryService userQueryService;
    private final UserCardAssembler userCardAssembler;
    private final RecommendCache recommendCache;

    public RecommendService(UserQueryService userQueryService,
                            UserCardAssembler userCardAssembler,
                            RecommendCache recommendCache) {
        this.userQueryService = userQueryService;
        this.userCardAssembler = userCardAssembler;
        this.recommendCache = recommendCache;
    }

    public RecommendResponse getRecommendations(Long viewerId, boolean refresh) {
        if (!refresh) {
            RecommendResponse cached = recommendCache.get(viewerId);
            if (cached != null) {
                return cached;
            }
        }
        UserCard viewerCard = userCardAssembler.assembleFullProfileCard(viewerId);
        if (viewerCard == null) {
            return new RecommendResponse(List.of(), true, "完善标签让推荐更准");
        }
        boolean needMoreTags = viewerCard.tags().size() < MIN_TAGS_HINT_THRESHOLD;
        String hint = needMoreTags ? "完善标签让推荐更准" : null;

        List<Long> candidateIds = userQueryService.listRecommendCandidateIds(viewerId);
        if (candidateIds.isEmpty()) {
            RecommendResponse empty = new RecommendResponse(List.of(), needMoreTags, hint);
            recommendCache.put(viewerId, empty);
            return empty;
        }

        Map<Long, UserCard> candidateFullMap = userCardAssembler.assembleFullCardMap(candidateIds);
        RecommendScorer.UserFeature viewerFeature = toFeature(viewerCard);

        List<RecommendItem> scored = new ArrayList<>();
        for (Long candidateId : candidateIds) {
            UserCard full = candidateFullMap.get(candidateId);
            if (full == null) {
                continue;
            }
            RecommendScorer.ScoreResult result = RecommendScorer.score(viewerFeature, toFeature(full));
            if (result == null) {
                continue;
            }
            scored.add(new RecommendItem(truncateTags(full), result.score(), result.reason()));
        }
        scored.sort(Comparator
                .comparingInt(RecommendItem::score).reversed()
                .thenComparing((RecommendItem item) -> item.user().id(), Comparator.reverseOrder()));

        List<RecommendItem> top = scored.size() > MAX_RESULTS ? scored.subList(0, MAX_RESULTS) : scored;
        RecommendResponse response = new RecommendResponse(List.copyOf(top), needMoreTags, hint);
        recommendCache.put(viewerId, response);
        return response;
    }

    private static RecommendScorer.UserFeature toFeature(UserCard card) {
        List<String> tagNames = card.tags().stream().map(TagDto::name).toList();
        return new RecommendScorer.UserFeature(
                card.id(), tagNames, card.school(), card.city(), card.majorOrJob(), card.age());
    }

    private static UserCard truncateTags(UserCard full) {
        if (full.tags().size() <= CARD_TAG_LIMIT) {
            return full;
        }
        return new UserCard(
                full.id(), full.nickname(), full.avatarUrl(), full.coverUrl(), full.gender(), full.age(),
                full.city(), full.school(), full.majorOrJob(), full.bio(), full.currentStatus(),
                full.tags().subList(0, CARD_TAG_LIMIT), full.online());
    }
}
