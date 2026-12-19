package com.monoglow;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;

import net.fabricmc.loader.api.FabricLoader;

import java.io.IOException;
import java.io.Reader;
import java.io.Writer;

import java.nio.file.Files;
import java.nio.file.Path;

public class MonoGlowConfig {

    private static final Gson GSON =
            new GsonBuilder().setPrettyPrinting().create();

    private static final Path FILE =
            FabricLoader.getInstance()
                    .getConfigDir()
                    .resolve("monoglow.json");

    public static MonoGlowConfig INSTANCE =
            new MonoGlowConfig();

    public boolean enabled = true;

    public boolean hideHands = true;
public boolean showEmptyHand = false;

    public boolean mainHand = true;
    public boolean offHand = true;

    public boolean softGlow = true;
    public boolean buttonSounds = true;

    public boolean animatedGui = true;

    public int thickness = 2;
    public int speed = 50;
    public int glowIntensity = 75;

    public int animationMode = 0;
    // Storm Clouds

public boolean stormClouds = true;

public boolean cloudLightning = true;

public int cloudDensity = 85;

public int cloudSpeed = 35;

public int cloudQuality = 1;

    public static final String[] MODES = {
            "Rotating Wave",
            "Breathing",
            "Electric",
            "Static White",
            "Static Black",
            "Gradient"
    };

    public static void load() {

        if (!Files.exists(FILE)) {
            save();
            return;
        }

        try (Reader reader = Files.newBufferedReader(FILE)) {

            MonoGlowConfig config =
                    GSON.fromJson(reader, MonoGlowConfig.class);

            if (config != null) {
                INSTANCE = config;
                INSTANCE.validate();
            }

        } catch (Exception e) {

            MonoGlowClient.LOGGER.error(
                    "Failed to load MonoGlow settings", e
            );
        }
    }

    public void validate() {

        thickness = Math.clamp(thickness, 1, 6);
        speed = Math.clamp(speed, 0, 100);
        glowIntensity = Math.clamp(glowIntensity, 0, 100);

        animationMode = Math.clamp(
                animationMode,
                0,
                MODES.length - 1
        );
    }

    public static void save() {

        INSTANCE.validate();

        try {

            Files.createDirectories(FILE.getParent());

            try (Writer writer = Files.newBufferedWriter(FILE)) {

                GSON.toJson(INSTANCE, writer);
            }

        } catch (IOException e) {

            MonoGlowClient.LOGGER.error(
                    "Failed to save MonoGlow settings", e
            );
        }
    }

    public static void reset() {

        INSTANCE = new MonoGlowConfig();

        save();
    }

    public void nextAnimation() {

        animationMode =
                (animationMode + 1) % MODES.length;
    }

    public String getAnimationName() {

        return MODES[animationMode];
    }
}
