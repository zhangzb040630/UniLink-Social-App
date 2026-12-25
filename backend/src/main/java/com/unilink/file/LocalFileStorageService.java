package com.unilink.file;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

@Service
public class LocalFileStorageService implements FileStorageService {

    private static final Set<String> ALLOWED_TYPES = Set.of(
            "image/jpeg", "image/png", "image/webp", "image/gif");
    private static final Map<String, Set<String>> EXTS_BY_TYPE = Map.of(
            "image/jpeg", Set.of("jpg", "jpeg"),
            "image/png", Set.of("png"),
            "image/webp", Set.of("webp"),
            "image/gif", Set.of("gif"));
    private static final Map<String, String> CANONICAL_EXT = Map.of(
            "image/jpeg", "jpg", "image/png", "png", "image/webp", "webp", "image/gif", "gif");
    private static final Set<String> ALLOWED_SCENES = Set.of(
            "avatar", "profile-cover", "post", "team-cover", "chat", "misc");
    private static final long MAX_SIZE = 10L * 1024 * 1024;

    private final Path root;

    public LocalFileStorageService(@Value("${unilink.upload.dir:uploads}") String dir) {
        this.root = Paths.get(dir).toAbsolutePath().normalize();
    }

    @Override
    public String store(MultipartFile file, String scene) {
        String s = (scene == null || scene.isBlank()) ? "misc" : scene.strip();
        if (!ALLOWED_SCENES.contains(s)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "不支持的上传场景");
        }
        if (file == null || file.isEmpty()) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "文件不能为空");
        }
        if (file.getSize() > MAX_SIZE) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "图片不能超过 10MB");
        }
        String type = file.getContentType();
        if (type == null || !ALLOWED_TYPES.contains(type)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "仅支持 jpg/png/webp/gif 图片");
        }
        String original = file.getOriginalFilename();
        String ext = original == null || !original.contains(".")
                ? "" : original.substring(original.lastIndexOf('.') + 1).toLowerCase();
        if (!EXTS_BY_TYPE.get(type).contains(ext)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "文件扩展名与类型不匹配");
        }
        if (!matchesMagicBytes(file, type)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "文件内容与图片类型不匹配");
        }
        String stored = UUID.randomUUID().toString().replace("-", "") + "." + CANONICAL_EXT.get(type);
        try {
            Path dir = root.resolve(s).normalize();
            Files.createDirectories(dir);
            Path target = dir.resolve(stored).normalize();
            if (!target.startsWith(root)) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "非法路径");
            }
            file.transferTo(target.toFile());
        } catch (IOException e) {
            throw new BusinessException(ErrorCode.INTERNAL_ERROR, "图片保存失败");
        }
        return "/uploads/" + s + "/" + stored;
    }

    private boolean matchesMagicBytes(MultipartFile file, String contentType) {
        try (var in = file.getInputStream()) {
            byte[] header = in.readNBytes(12);
            return switch (contentType) {
                case "image/jpeg" -> header.length >= 3
                        && (header[0] & 0xFF) == 0xFF && (header[1] & 0xFF) == 0xD8 && (header[2] & 0xFF) == 0xFF;
                case "image/png" -> header.length >= 8
                        && (header[0] & 0xFF) == 0x89 && header[1] == 'P' && header[2] == 'N' && header[3] == 'G'
                        && header[4] == 0x0D && header[5] == 0x0A && header[6] == 0x1A && header[7] == 0x0A;
                case "image/gif" -> header.length >= 6
                        && header[0] == 'G' && header[1] == 'I' && header[2] == 'F' && header[3] == '8'
                        && (header[4] == '7' || header[4] == '9') && header[5] == 'a';
                case "image/webp" -> header.length >= 12
                        && header[0] == 'R' && header[1] == 'I' && header[2] == 'F' && header[3] == 'F'
                        && header[8] == 'W' && header[9] == 'E' && header[10] == 'B' && header[11] == 'P';
                default -> false;
            };
        } catch (IOException e) {
            return false;
        }
    }
}
