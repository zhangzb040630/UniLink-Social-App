package com.unilink.common.api;

import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

import java.util.List;

public final class PageUtils {

    private PageUtils() {
    }

    public static <T> Page<T> of(Integer page, Integer pageSize) {
        int p = (page == null || page < 1) ? 1 : page;
        int s = (pageSize == null) ? 20 : Math.min(Math.max(pageSize, 1), 50);
        return new Page<>(p, s);
    }

    public static <T, R> PageResult<R> result(IPage<T> page, List<R> list) {
        return new PageResult<>(list, page.getTotal(), (int) page.getCurrent(), (int) page.getSize());
    }
}
