package com.monoglow.rendering;

import com.monoglow.MonoGlowClient;
import com.monoglow.MonoGlowConfig;

import com.mojang.blaze3d.opengl.GlTexture;
import com.mojang.blaze3d.pipeline.RenderTarget;

import net.minecraft.client.Minecraft;

import java.nio.ByteBuffer;

import static org.lwjgl.opengl.GL33C.*;

public final class NightVisionRenderer {

    private static MonoGlowShader shader;

    private static int framebuffer;
    private static int sceneTexture;

    private static int vertexArray;
    private static int sampler;

    private static int textureWidth;
    private static int textureHeight;

    private static boolean initialized;
    private static boolean failed;

    private static final int[] VIEWPORT =
        new int[4];

    private NightVisionRenderer() {
    }

    private static void initialize()
        throws Exception {

        shader = new MonoGlowShader(
            "item_outline.vsh",
            "night_vision.fsh"
        );

        framebuffer = glGenFramebuffers();

        sceneTexture = glGenTextures();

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

        glSamplerParameteri(
            sampler,
            GL_TEXTURE_WRAP_S,
            GL_CLAMP_TO_EDGE
        );

        glSamplerParameteri(
            sampler,
            GL_TEXTURE_WRAP_T,
            GL_CLAMP_TO_EDGE
        );

        initialized = true;

        MonoGlowClient.LOGGER.info(
            "MonoGlow Night Vision initialized."
        );
    }

    private static void resize(
        int width,
        int height
    ) {

        if (
            textureWidth == width &&
            textureHeight == height
        ) {

            return;
        }

        glBindTexture(
            GL_TEXTURE_2D,
            sceneTexture
        );

        glTexImage2D(
            GL_TEXTURE_2D,
            0,
            GL_RGBA8,
            width,
            height,
            0,
            GL_RGBA,
            GL_UNSIGNED_BYTE,
            (ByteBuffer) null
        );

        glTexParameteri(
            GL_TEXTURE_2D,
            GL_TEXTURE_MIN_FILTER,
            GL_NEAREST
        );

        glTexParameteri(
            GL_TEXTURE_2D,
            GL_TEXTURE_MAG_FILTER,
            GL_NEAREST
        );

        textureWidth = width;
        textureHeight = height;
    }

    public static void render() {

        if (
            failed ||
            !MonoGlowConfig.INSTANCE.nightVision
        ) {

            return;
        }

        Minecraft mc =
            Minecraft.getInstance();

        if (
            mc.level == null ||
            mc.player == null
        ) {

            return;
        }

        try {

            RenderTarget target =
                mc.getMainRenderTarget();

            if (!(target.getColorTexture()
                instanceof GlTexture color)) {

                return;
            }

            if (!(target.getDepthTexture()
                instanceof GlTexture depth)) {

                return;
            }

            if (
                target.width <= 0 ||
                target.height <= 0
            ) {

                return;
            }

            draw(
                color.glId(),
                depth.glId(),
                target.width,
                target.height
            );

        } catch (Exception | LinkageError error) {

            failed = true;

            MonoGlowClient.LOGGER.error(
                "Night Vision rendering failed.",
                error
            );
        }
    }

    private static void draw(
        int color,
        int depth,
        int width,
        int height
    ) throws Exception {

        int oldDraw =
            glGetInteger(
                GL_DRAW_FRAMEBUFFER_BINDING
            );

        int oldRead =
            glGetInteger(
                GL_READ_FRAMEBUFFER_BINDING
            );

        int oldProgram =
            glGetInteger(GL_CURRENT_PROGRAM);

        int oldVao =
            glGetInteger(GL_VERTEX_ARRAY_BINDING);

        int oldActive =
            glGetInteger(GL_ACTIVE_TEXTURE);

        glGetIntegerv(
            GL_VIEWPORT,
            VIEWPORT
        );

        boolean oldDepth =
            glIsEnabled(GL_DEPTH_TEST);

        boolean oldBlend =
            glIsEnabled(GL_BLEND);

        boolean oldCull =
            glIsEnabled(GL_CULL_FACE);

        boolean oldScissor =
            glIsEnabled(GL_SCISSOR_TEST);

        glActiveTexture(GL_TEXTURE0);

        int oldTexture0 =
            glGetInteger(GL_TEXTURE_BINDING_2D);

        int oldSampler0 =
            glGetInteger(GL_SAMPLER_BINDING);

        glActiveTexture(GL_TEXTURE1);

        int oldTexture1 =
            glGetInteger(GL_TEXTURE_BINDING_2D);

        int oldSampler1 =
            glGetInteger(GL_SAMPLER_BINDING);

        glActiveTexture(GL_TEXTURE0);

        try {

            if (!initialized) {

                initialize();
            }

            resize(
                width,
                height
            );

            glBindFramebuffer(
                GL_FRAMEBUFFER,
                framebuffer
            );

            glFramebufferTexture2D(
                GL_FRAMEBUFFER,
                GL_COLOR_ATTACHMENT0,
                GL_TEXTURE_2D,
                color,
                0
            );

            glReadBuffer(
                GL_COLOR_ATTACHMENT0
            );

            glDrawBuffer(
                GL_COLOR_ATTACHMENT0
            );

            if (
                glCheckFramebufferStatus(
                    GL_FRAMEBUFFER
                ) != GL_FRAMEBUFFER_COMPLETE
            ) {

                throw new IllegalStateException(
                    "Night Vision framebuffer incomplete."
                );
            }

            glDisable(GL_SCISSOR_TEST);

            // Copy scene before applying brightness.

            glBindTexture(
                GL_TEXTURE_2D,
                sceneTexture
            );

            glCopyTexSubImage2D(
                GL_TEXTURE_2D,
                0,
                0,
                0,
                0,
                0,
                width,
                height
            );

            glViewport(
                0,
                0,
                width,
                height
            );

            glDisable(GL_DEPTH_TEST);

            glDisable(GL_CULL_FACE);

            glDisable(GL_BLEND);

            glActiveTexture(GL_TEXTURE0);

            glBindTexture(
                GL_TEXTURE_2D,
                sceneTexture
            );

            glBindSampler(
                0,
                sampler
            );

            glActiveTexture(GL_TEXTURE1);

            glBindTexture(
                GL_TEXTURE_2D,
                depth
            );

            glBindSampler(
                1,
                sampler
            );

            shader.bind();

            shader.setInt(
                "SceneTexture",
                0
            );

            shader.setInt(
                "DepthTexture",
                1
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

            glBindVertexArray(oldVao);

            glUseProgram(oldProgram);

            glActiveTexture(GL_TEXTURE0);

            glBindTexture(
                GL_TEXTURE_2D,
                oldTexture0
            );

            glBindSampler(
                0,
                oldSampler0
            );

            glActiveTexture(GL_TEXTURE1);

            glBindTexture(
                GL_TEXTURE_2D,
                oldTexture1
            );

            glBindSampler(
                1,
                oldSampler1
            );

            glActiveTexture(oldActive);

            glBindFramebuffer(
                GL_DRAW_FRAMEBUFFER,
                oldDraw
            );

            glBindFramebuffer(
                GL_READ_FRAMEBUFFER,
                oldRead
            );

            glViewport(
                VIEWPORT[0],
                VIEWPORT[1],
                VIEWPORT[2],
                VIEWPORT[3]
            );

            restore(
                GL_DEPTH_TEST,
                oldDepth
            );

            restore(
                GL_BLEND,
                oldBlend
            );

            restore(
                GL_CULL_FACE,
                oldCull
            );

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
