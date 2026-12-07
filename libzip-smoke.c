#include <zip.h>
int main(void){ int e=0; zip_t *z=zip_open("smoke.zip", ZIP_CREATE|ZIP_TRUNCATE,&e); if(!z) return 1; zip_source_t *s=zip_source_buffer(z,"ok",2,0); if(!s || zip_file_add(z,"test.txt",s,0)<0) return 2; return zip_close(z)!=0; }
