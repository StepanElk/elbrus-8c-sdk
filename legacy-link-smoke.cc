#include <hpdf.h>
#include <zip.h>
#include <zlib.h>
#include <jsoncpp/json/json.h>
int main() {
  HPDF_Doc pdf=HPDF_New(nullptr,nullptr);
  if (!pdf) return 1;
  HPDF_Free(pdf);
  int err=0;
  auto* z=zip_open("smoke.zip", ZIP_CREATE|ZIP_TRUNCATE,&err);
  if (!z) return 2;
  auto* src=zip_source_buffer(z,"ok",2,0);
  if (!src || zip_file_add(z,"test.txt",src,0)<0 || zip_close(z)!=0) return 3;
  Json::Value j;
  j["version"]=ZLIB_VERSION;
  return j["version"].asString().empty();
}
