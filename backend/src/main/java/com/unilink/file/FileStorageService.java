package com.unilink.file;

import org.springframework.web.multipart.MultipartFile;

public interface FileStorageService {

    /**
     * 保存图片并返回可访问的相对 URL（形如 /uploads/{scene}/{uuid}.{ext}）。
     *
     * @param scene avatar | post | team-cover | chat | misc
     */
    String store(MultipartFile file, String scene);
}
