package com.monoglow.rendering;

import com.monoglow.MonoGlowClient;
import com.monoglow.MonoGlowConfig;

import com.mojang.blaze3d.opengl.GlTexture;
import com.mojang.blaze3d.pipeline.RenderTarget;

import net.minecraft.client.Minecraft;
import net.minecraft.world.level.Level;

import static org.lwjgl.opengl.GL11.*;
import static org.lwjgl.opengl.GL13.*;
import static org.lwjgl.opengl.GL14.*;
import static org.lwjgl.opengl.GL20.*;
import static org.lwjgl.opengl.GL30.*;
import static org.lwjgl.opengl.GL33.*;

public final class StormCloudRenderer {

    private static MonoGlowShader shader;

    private static int framebuffer = 0;
    private static int vertexArray = 0;
    private static int sampler = 0;

    private static boolean initialized = false;
    private static boolean failed = false;

    private static final long START_TIME =
            System.nanoTime();

    private static final int[] VIEWPORT =
            new int[4];

    private StormCloudRenderer() {
    }

    private static void initialize()
            throws Exception {

        shader = new MonoGlowShader(
                "item_outline.vsh",
                "storm_clouds.fsh"
        );

        framebuffer = glGenFramebuffers();

        vertexArray = glGenVertexArrays();

        sampler = glGenSamplers();

        glSamplerParameteri(
                sampler,
                GL_TEXTURE_MIN_FILTER,
                GL_NEAREST
        );

        glSamplerParameteri(
                sampler,
                GL_TEXTURE_MAG_FILTER,
                GL_NEAREST
        );

        glSamplerParameteri(
                sampler,
                GL_TEXTURE_COMPARE_MODE,
                GL_NONE
        );

        initialized = true;

        MonoGlowClient.LOGGER.info(
                "Storm Clouds initialized successfully."
        );
    }

    public static void render() {

        if (failed) {
            return;
        }

        Minecraft minecraft =
                Minecraft.getInstance();

        MonoGlowConfig config =
                MonoGlowConfig.INSTANCE;

        if (!config.stormClouds) {
            return;
        }

        if (minecraft.player == null) {
            return;
        }

        if (minecraft.level == null) {
            return;
        }

        if (!minecraft.level.dimension()
                .equals(Level.OVERWORLD)) {

            return;
        }

        try {

            if (!initialized) {
                initialize();
            }

            RenderTarget target =
                    minecraft.getMainRenderTarget();

            if (!(target.getColorTexture()
                    instanceof GlTexture color)) {

                return;
            }

            if (!(target.getDepthTexture()
                    instanceof GlTexture depth)) {

                return;
            }

            int width = target.width;

            int height = target.height;

            if (width <= 0 || height <= 0) {
                return;
            }

            float yaw =
                    minecraft.player.getYRot();

            float pitch =
                    minecraft.player.getXRot();

            float fov =
                    minecraft.options.fov().get();

            draw(
                    color.glId(),
                    depth.glId(),
                    width,
                    height,
                    yaw,
                    pitch,
                    fov,
                    config
            );

        } catch (Exception | LinkageError error) {

            failed = true;

            MonoGlowClient.LOGGER.error(
                    "Storm Clouds disabled after rendering error.",
                    error
            );
        }
    }

    private static void draw(
            int colorTexture,
            int depthTexture,
            int width,
            int height,
            float yaw,
            float pitch,
            float fov,
            MonoGlowConfig config
    ) {

        int previousFramebuffer =
                glGetInteger(
                        GL_DRAW_FRAMEBUFFER_BINDING
                );

        int previousProgram =
                glGetInteger(
                        GL_CURRENT_PROGRAM
                );

        int previousVertexArray =
                glGetInteger(
                        GL_VERTEX_ARRAY_BINDING
                );

        int previousActiveTexture =
                glGetInteger(
                        GL_ACTIVE_TEXTURE
                );

        glGetIntegerv(
                GL_VIEWPORT,
                VIEWPORT
        );

        boolean previousDepth =
                glIsEnabled(GL_DEPTH_TEST);

        boolean previousBlend =
                glIsEnabled(GL_BLEND);

        boolean previousCull =
                glIsEnabled(GL_CULL_FACE);

        boolean previousScissor =
                glIsEnabled(GL_SCISSOR_TEST);

        int previousSrcRgb =
                glGetInteger(GL_BLEND_SRC_RGB);

        int previousDstRgb =
                glGetInteger(GL_BLEND_DST_RGB);

        int previousSrcAlpha =
                glGetInteger(GL_BLEND_SRC_ALPHA);

        int previousDstAlpha =
                glGetInteger(GL_BLEND_DST_ALPHA);

        int previousEquationRgb =
                glGetInteger(GL_BLEND_EQUATION_RGB);

        int previousEquationAlpha =
                glGetInteger(GL_BLEND_EQUATION_ALPHA);

        glActiveTexture(GL_TEXTURE0);

        int previousTexture =
                glGetInteger(GL_TEXTURE_BINDING_2D);

        int previousSampler =
                glGetInteger(GL_SAMPLER_BINDING);

        try {

            glBindFramebuffer(
                    GL_DRAW_FRAMEBUFFER,
                    framebuffer
            );

            glFramebufferTexture2D(
                    GL_DRAW_FRAMEBUFFER,
                    GL_COLOR_ATTACHMENT0,
                    GL_TEXTURE_2D,
                    colorTexture,
                    0
            );

            glDrawBuffer(
                    GL_COLOR_ATTACHMENT0
            );

            int status =
                    glCheckFramebufferStatus(
                            GL_DRAW_FRAMEBUFFER
                    );

            if (status != GL_FRAMEBUFFER_COMPLETE) {

                throw new IllegalStateException(
                        "Storm framebuffer incomplete: "
                                + status
                );
            }

            glViewport(
                    0,
                    0,
                    width,
                    height
            );

            glDisable(GL_DEPTH_TEST);

            glDisable(GL_CULL_FACE);

            glDisable(GL_SCISSOR_TEST);

            glEnable(GL_BLEND);

            glBlendEquation(GL_FUNC_ADD);

            glBlendFuncSeparate(
                    GL_SRC_ALPHA,
                    GL_ONE_MINUS_SRC_ALPHA,
                    GL_ZERO,
                    GL_ONE
            );

            glBindTexture(
                    GL_TEXTURE_2D,
                    depthTexture
            );

            glBindSampler(
                    0,
                    sampler
            );

            shader.bind();

            float time =
                    (System.nanoTime() - START_TIME)
                            / 1_000_000_000.0f;

            shader.setInt(
                    "DepthTexture",
                    0
            );

            shader.setVec2(
                    "Resolution",
                    width,
                    height
            );

            shader.setFloat(
                    "Time",
                    time
            );

            shader.setFloat(
                    "CameraYaw",
                    yaw
            );

            shader.setFloat(
                    "CameraPitch",
                    pitch
            );

            shader.setFloat(
                    "CameraFov",
                    fov
            );

            shader.setFloat(
                    "CloudSpeed",
                    config.cloudSpeed / 35.0f
            );

            shader.setFloat(
                    "CloudDensity",
                    config.cloudDensity / 100.0f
            );

            shader.setInt(
                    "Lightning",
                    config.cloudLightning ? 1 : 0
            );

            shader.setInt(
                    "CloudQuality",
                    config.cloudQuality
            );

            glBindVertexArray(
                    vertexArray
            );

            glDrawArrays(
                    GL_TRIANGLES,
                    0,
                    3
            );

        } finally {

            glBindVertexArray(
                    previousVertexArray
            );

            glUseProgram(
                    previousProgram
            );

            glBindSampler(
                    0,
                    previousSampler
            );

            glBindTexture(
                    GL_TEXTURE_2D,
                    previousTexture
            );

            glActiveTexture(
                    previousActiveTexture
            );

            glBindFramebuffer(
                    GL_DRAW_FRAMEBUFFER,
                    previousFramebuffer
            );

            glViewport(
                    VIEWPORT[0],
                    VIEWPORT[1],
                    VIEWPORT[2],
                    VIEWPORT[3]
            );

            glBlendFuncSeparate(
                    previousSrcRgb,
                    previousDstRgb,
                    previousSrcAlpha,
                    previousDstAlpha
            );

            glBlendEquationSeparate(
                    previousEquationRgb,
                    previousEquationAlpha
            );

            restore(
                    GL_DEPTH_TEST,
                    previousDepth
            );

            restore(
                    GL_BLEND,
                    previousBlend
            );

            restore(
                    GL_CULL_FACE,
                    previousCull
            );

            restore(
                    GL_SCISSOR_TEST,
                    previousScissor
            );
        }
    }

    private static void restore(
            int capability,
            boolean enabled
    ) {

        if (enabled) {

            glEnable(capability);

        } else {

            glDisable(capability);
        }
    }
}
