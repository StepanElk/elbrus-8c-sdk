/* GNU ld script: keep libHaru and its dependencies in link order. */
INPUT ( libhpdf.a AS_NEEDED ( libz.so libm.so ) )
