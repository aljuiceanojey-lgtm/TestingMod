package com.monoglow.rendering;

import com.monoglow.MonoGlowClient;
import com.monoglow.MonoGlowConfig;

import com.mojang.blaze3d.opengl.GlTexture;
import com.mojang.blaze3d.pipeline.RenderTarget;

import net.minecraft.client.Minecraft;

import static org.lwjgl.opengl.GL11.*;
import static org.lwjgl.opengl.GL13.*;
import static org.lwjgl.opengl.GL14.*;
import static org.lwjgl.opengl.GL20.*;
import static org.lwjgl.opengl.GL30.*;
import static org.lwjgl.opengl.GL33.*;

public final class ItemOutlineRenderer {

    private static MonoGlowShader shader;

    private static int framebuffer;
    private static int vertexArray;
    private static int depthSampler;

    private static boolean failed;
    private static boolean initialized;

    private static final long START =
            System.nanoTime();

    private ItemOutlineRenderer() {
    }

    private static void initialize()
            throws Exception {

        shader = new MonoGlowShader();

        framebuffer = glGenFramebuffers();

        vertexArray = glGenVertexArrays();

        depthSampler = glGenSamplers();

        glSamplerParameteri(
                depthSampler,
                GL_TEXTURE_MIN_FILTER,
                GL_NEAREST
        );

        glSamplerParameteri(
                depthSampler,
                GL_TEXTURE_MAG_FILTER,
                GL_NEAREST
        );

        glSamplerParameteri(
                depthSampler,
                GL_TEXTURE_COMPARE_MODE,
                GL_NONE
        );

        initialized = true;

        MonoGlowClient.LOGGER.info(
                "MonoGlow outline renderer initialized"
        );
    }

    public static void render() {

        if (failed) {
            return;
        }

        Minecraft client =
                Minecraft.getInstance();

        MonoGlowConfig config =
                MonoGlowConfig.INSTANCE;

        if (!config.enabled) {
            return;
        }

        if (client.player == null ||
                client.level == null) {
            return;
        }

        if (!client.options
                .getCameraType()
                .isFirstPerson()) {
            return;
        }

        boolean main =
                config.mainHand
                && !client.player
                .getMainHandItem()
                .isEmpty();

        boolean off =
                config.offHand
                && !client.player
                .getOffhandItem()
                .isEmpty();

        if (!main && !off) {
            return;
        }

        try {

            if (!initialized) {
                initialize();
            }

            RenderTarget target =
                    client.getMainRenderTarget();

            if (!(target.getColorTexture()
                    instanceof GlTexture color)) {
                return;
            }

            if (!(target.getDepthTexture()
                    instanceof GlTexture depth)) {
                return;
            }

            draw(
                    color.glId(),
                    depth.glId(),
                    target.width,
                    target.height,
                    config
            );

        } catch (Exception | LinkageError error) {

            failed = true;

            MonoGlowClient.LOGGER.error(
                    "MonoGlow renderer failed",
                    error
            );
        }
    }

    private static void draw(
            int colorTexture,
            int depthTexture,
            int width,
            int height,
            MonoGlowConfig config
    ) {

        if (width <= 0 || height <= 0) {
            return;
        }

        int oldFramebuffer =
                glGetInteger(
                        GL_DRAW_FRAMEBUFFER_BINDING
                );

        int oldProgram =
                glGetInteger(GL_CURRENT_PROGRAM);

        int oldVao =
                glGetInteger(
                        GL_VERTEX_ARRAY_BINDING
                );

        int oldActiveTexture =
                glGetInteger(GL_ACTIVE_TEXTURE);

        int[] viewport = new int[4];

        glGetIntegerv(GL_VIEWPORT, viewport);

        boolean oldBlend =
                glIsEnabled(GL_BLEND);

        boolean oldDepth =
                glIsEnabled(GL_DEPTH_TEST);

        boolean oldCull =
                glIsEnabled(GL_CULL_FACE);

        boolean oldScissor =
                glIsEnabled(GL_SCISSOR_TEST);

        int oldSrcRgb =
                glGetInteger(GL_BLEND_SRC_RGB);

        int oldDstRgb =
                glGetInteger(GL_BLEND_DST_RGB);

        int oldSrcAlpha =
                glGetInteger(GL_BLEND_SRC_ALPHA);

        int oldDstAlpha =
                glGetInteger(GL_BLEND_DST_ALPHA);

        int oldEquationRgb =
                glGetInteger(GL_BLEND_EQUATION_RGB);

        int oldEquationAlpha =
                glGetInteger(GL_BLEND_EQUATION_ALPHA);

        glActiveTexture(GL_TEXTURE0);

        int oldTexture =
                glGetInteger(GL_TEXTURE_BINDING_2D);

        int oldSampler =
                glGetInteger(GL_SAMPLER_BINDING);

        try {

            glBindFramebuffer(
                    GL_DRAW_FRAMEBUFFER,
                    framebuffer
            );

            // Attach only the color texture.
            // Depth is sampled separately.

            glFramebufferTexture2D(
                    GL_DRAW_FRAMEBUFFER,
                    GL_COLOR_ATTACHMENT0,
                    GL_TEXTURE_2D,
                    colorTexture,
                    0
            );

            glDrawBuffer(GL_COLOR_ATTACHMENT0);

            if (glCheckFramebufferStatus(
                    GL_DRAW_FRAMEBUFFER
            ) != GL_FRAMEBUFFER_COMPLETE) {

                throw new IllegalStateException(
                        "Incomplete MonoGlow framebuffer"
                );
            }

            glViewport(0, 0, width, height);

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

            glBindSampler(0, depthSampler);

            shader.bind();

            float time =
                    (System.nanoTime() - START)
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
                    "Thickness",
                    config.thickness
            );

            shader.setFloat(
                    "Speed",
                    config.speed / 50.0f
            );

            shader.setFloat(
                    "GlowIntensity",
                    config.glowIntensity / 100.0f
            );

            shader.setInt(
                    "AnimationMode",
                    config.animationMode
            );

            shader.setInt(
                    "SoftGlow",
                    config.softGlow ? 1 : 0
            );

            glBindVertexArray(vertexArray);

            glDrawArrays(
                    GL_TRIANGLES,
                    0,
                    3
            );

        } finally {

            glBindVertexArray(oldVao);

            glUseProgram(oldProgram);

            glBindSampler(0, oldSampler);

            glBindTexture(
                    GL_TEXTURE_2D,
                    oldTexture
            );

            glActiveTexture(oldActiveTexture);

            glBindFramebuffer(
                    GL_DRAW_FRAMEBUFFER,
                    oldFramebuffer
            );

            glViewport(
                    viewport[0],
                    viewport[1],
                    viewport[2],
                    viewport[3]
            );

            glBlendFuncSeparate(
                    oldSrcRgb,
                    oldDstRgb,
                    oldSrcAlpha,
                    oldDstAlpha
            );

            glBlendEquationSeparate(
                    oldEquationRgb,
                    oldEquationAlpha
            );

            restore(GL_BLEND, oldBlend);

            restore(GL_DEPTH_TEST, oldDepth);

            restore(GL_CULL_FACE, oldCull);

            restore(
                    GL_SCISSOR_TEST,
                    oldScissor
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
