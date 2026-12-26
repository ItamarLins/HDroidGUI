#include <jni.h>
#include <stdint.h>
#include <openssl/crypto.h>
#include <openssl/core_names.h>
#include <openssl/kdf.h>
#include <openssl/params.h>

JNIEXPORT jboolean JNICALL
Java_su_harbour_hDroidGUI_NativeArgon2_verify(JNIEnv *env, jobject self,
    jbyteArray password, jbyteArray salt, jint memory, jint iterations,
    jint lanes, jbyteArray expected)
{
    unsigned char pass[128] = {0}, saltbuf[64] = {0}, hash[64] = {0}, actual[64] = {0};
    jsize plen, slen, hlen;
    uint32_t mem, iter, parallel, threads = 1, version = 0x13;
    EVP_KDF *kdf = NULL;
    EVP_KDF_CTX *ctx = NULL;
    OSSL_PARAM params[8];
    jboolean ok = JNI_FALSE;
    (void) self;
    if (!password || !salt || !expected) return JNI_FALSE;
    plen = (*env)->GetArrayLength(env, password);
    slen = (*env)->GetArrayLength(env, salt);
    hlen = (*env)->GetArrayLength(env, expected);
    if (plen < 1 || plen > 128 || slen < 8 || slen > 64 || hlen < 16 || hlen > 64 ||
        memory < 8 || memory > 65536 || iterations < 1 || iterations > 4 ||
        lanes < 1 || lanes > 4 || memory < 8 * lanes) return JNI_FALSE;
    (*env)->GetByteArrayRegion(env, password, 0, plen, (jbyte *) pass);
    (*env)->GetByteArrayRegion(env, salt, 0, slen, (jbyte *) saltbuf);
    (*env)->GetByteArrayRegion(env, expected, 0, hlen, (jbyte *) hash);
    if ((*env)->ExceptionCheck(env)) goto cleanup;
    mem = (uint32_t) memory; iter = (uint32_t) iterations; parallel = (uint32_t) lanes;
    params[0] = OSSL_PARAM_construct_octet_string(OSSL_KDF_PARAM_PASSWORD, pass, plen);
    params[1] = OSSL_PARAM_construct_octet_string(OSSL_KDF_PARAM_SALT, saltbuf, slen);
    params[2] = OSSL_PARAM_construct_uint32(OSSL_KDF_PARAM_ITER, &iter);
    params[3] = OSSL_PARAM_construct_uint32(OSSL_KDF_PARAM_ARGON2_MEMCOST, &mem);
    params[4] = OSSL_PARAM_construct_uint32(OSSL_KDF_PARAM_ARGON2_LANES, &parallel);
    params[5] = OSSL_PARAM_construct_uint32(OSSL_KDF_PARAM_THREADS, &threads);
    params[6] = OSSL_PARAM_construct_uint32(OSSL_KDF_PARAM_ARGON2_VERSION, &version);
    params[7] = OSSL_PARAM_construct_end();
    kdf = EVP_KDF_fetch(NULL, "ARGON2ID", NULL);
    if (kdf && (ctx = EVP_KDF_CTX_new(kdf)) != NULL &&
        EVP_KDF_derive(ctx, actual, hlen, params) == 1 &&
        CRYPTO_memcmp(actual, hash, hlen) == 0) ok = JNI_TRUE;
cleanup:
    EVP_KDF_CTX_free(ctx);
    EVP_KDF_free(kdf);
    OPENSSL_cleanse(pass, sizeof(pass));
    OPENSSL_cleanse(actual, sizeof(actual));
    OPENSSL_cleanse(hash, sizeof(hash));
    OPENSSL_cleanse(saltbuf, sizeof(saltbuf));
    return ok;
}
