package com.unilink.user.service;

import java.security.SecureRandom;

/**
 * 新用户注册随机默认昵称生成器，避免直接暴露登录账号（username）。
 */
public final class DefaultNicknameGenerator {

    private static final SecureRandom RANDOM = new SecureRandom();

    private static final String[] ADJECTIVES = {
            "元气", "暖阳", "清风", "微光",
            "漫步", "拾光", "晴空", "软绵",
            "雀跃", "松弛", "慢热", "向日",
            "青柠", "白桃", "星野", "云端"
    };

    private static final String[] NOUNS = {
            "小橘", "旅人", "搭子", "猫猫",
            "书友", "岛民", "同学", "风铃",
            "星尘", "泡芙", "可颂", "松果",
            "小鹿", "灯塔", "白鹭", "汽水"
    };

    private DefaultNicknameGenerator() {
    }

    public static String generate() {
        String adj = ADJECTIVES[RANDOM.nextInt(ADJECTIVES.length)];
        String noun = NOUNS[RANDOM.nextInt(NOUNS.length)];
        int suffix = 10 + RANDOM.nextInt(90);
        return adj + noun + suffix;
    }
}
