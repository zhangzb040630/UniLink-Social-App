package com.unilink;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@MapperScan("com.unilink.**.mapper")
@EnableScheduling
public class UniLinkApplication {

    public static void main(String[] args) {
        SpringApplication.run(UniLinkApplication.class, args);
    }
}
