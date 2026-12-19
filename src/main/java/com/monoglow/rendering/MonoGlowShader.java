package com.monoglow.rendering;

import java.io.IOException;
import java.io.InputStream;

import java.nio.charset.StandardCharsets;

import static org.lwjgl.opengl.GL20.*;

public final class MonoGlowShader {

    private int program;

    public MonoGlowShader() throws IOException {

    this(
            "item_outline.vsh",
            "item_outline.fsh"
    );
}

public MonoGlowShader(
        String vertexFile,
        String fragmentFile
) throws IOException {

    String vertexSource = readShader(
            vertexFile
    );

    String fragmentSource = readShader(
            fragmentFile
    );

        int vertex = compile(
                GL_VERTEX_SHADER,
                vertexSource
        );

        int fragment = 0;

        try {

            fragment = compile(
                    GL_FRAGMENT_SHADER,
                    fragmentSource
            );

            program = glCreateProgram();

            glAttachShader(program, vertex);
            glAttachShader(program, fragment);

            glLinkProgram(program);

            if (glGetProgrami(
                    program,
                    GL_LINK_STATUS
            ) == 0) {

                String error =
                        glGetProgramInfoLog(program);

                glDeleteProgram(program);

                program = 0;

                throw new IllegalStateException(
                        "MonoGlow shader link failed: "
                        + error
                );
            }

        } finally {

            glDeleteShader(vertex);

            if (fragment != 0) {
                glDeleteShader(fragment);
            }
        }
    }

    private String readShader(String name)
            throws IOException {

        String path =
                "/assets/monoglow/shaders/" + name;

        try (InputStream stream =
                     MonoGlowShader.class
                             .getResourceAsStream(path)) {

            if (stream == null) {

                throw new IOException(
                        "Missing shader: " + path
                );
            }

            return new String(
                    stream.readAllBytes(),
                    StandardCharsets.UTF_8
            );
        }
    }

    private int compile(
            int type,
            String source
    ) {

        int shader = glCreateShader(type);

        glShaderSource(shader, source);
        glCompileShader(shader);

        if (glGetShaderi(
                shader,
                GL_COMPILE_STATUS
        ) == 0) {

            String error =
                    glGetShaderInfoLog(shader);

            glDeleteShader(shader);

            throw new IllegalStateException(
                    "MonoGlow shader compile failed: "
                    + error
            );
        }

        return shader;
    }

    public void bind() {

        glUseProgram(program);
    }

    public void setInt(
            String name,
            int value
    ) {

        glUniform1i(
                glGetUniformLocation(program, name),
                value
        );
    }

    public void setFloat(
            String name,
            float value
    ) {

        glUniform1f(
                glGetUniformLocation(program, name),
                value
        );
    }

    public void setVec2(
            String name,
            float x,
            float y
    ) {

        glUniform2f(
                glGetUniformLocation(program, name),
                x,
                y
        );
    }

    public void close() {

        if (program != 0) {

            glDeleteProgram(program);
            program = 0;
        }
    }
}
