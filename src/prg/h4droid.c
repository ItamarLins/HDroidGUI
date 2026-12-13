/* HDroidGUI - Harbour for Android GUI framework */
#include <jni.h>
#include <string.h>

#include "hbvm.h"
#include "hbapi.h"
#include "hbapiitm.h"
#include "hbapicdp.h"

static char * home_path;
static char * hrb_name;

/* A Harbour worker thread cannot reuse the JNI environment of the UI thread. */

typedef struct
{
   JNIEnv * env;
   jobject bridge;
} BridgeContext;
static _Thread_local BridgeContext * context_key;

static BridgeContext * current_context( void )
{
   return context_key;
}

static char * from_java( JNIEnv * env, jstring value )
{
   jclass type;
   jmethodID method;
   jstring charset;
   jbyteArray bytes;
   jsize length;
   char * result = NULL;

   if( ! value )
      return hb_strdup( "" );

   type = ( *env )->GetObjectClass( env, value );
   method = ( *env )->GetMethodID( env, type, "getBytes", "(Ljava/lang/String;)[B" );
   charset = ( *env )->NewStringUTF( env, "UTF-8" );
   bytes = method && charset ? ( jbyteArray ) ( *env )->CallObjectMethod( env, value, method, charset ) : NULL;
   if( bytes )
   {
      length = ( *env )->GetArrayLength( env, bytes );
      result = ( char * ) hb_xgrab( ( HB_SIZE ) length + 1 );
      ( *env )->GetByteArrayRegion( env, bytes, 0, length, ( jbyte * ) result );
      result[ length ] = '\0';
      ( *env )->DeleteLocalRef( env, bytes );
   }
   ( *env )->DeleteLocalRef( env, charset );
   ( *env )->DeleteLocalRef( env, type );
   return result ? result : hb_strdup( "" );
}

static jstring to_java( JNIEnv * env, const char * value )
{
   jstring result = NULL;
   if( value && *value )
   {
      jsize length = ( jsize ) strlen( value );
      jclass type = ( *env )->FindClass( env, "java/lang/String" );
      jmethodID constructor = type ? ( *env )->GetMethodID( env, type, "<init>", "([BLjava/lang/String;)V" ) : NULL;
      jbyteArray bytes = constructor ? ( *env )->NewByteArray( env, length ) : NULL;
      jstring charset = bytes ? ( *env )->NewStringUTF( env, "UTF-8" ) : NULL;
      if( charset )
      {
         ( *env )->SetByteArrayRegion( env, bytes, 0, length, ( const jbyte * ) value );
         if( ! ( *env )->ExceptionCheck( env ) )
            result = ( jstring ) ( *env )->NewObject( env, type, constructor, bytes, charset );
      }
      ( *env )->DeleteLocalRef( env, charset );
      ( *env )->DeleteLocalRef( env, bytes );
      ( *env )->DeleteLocalRef( env, type );
   }
   else
      result = ( *env )->NewStringUTF( env, "" );
   return result;
}

HB_FUNC( HD_HOMEDIR )
{
   hb_retc( home_path ? home_path : "" );
}

HB_FUNC( HD_CALLJAVA_S_V )
{
   BridgeContext * context = current_context();
   if( context && ! ( *context->env )->ExceptionCheck( context->env ) )
   {
      JNIEnv * env = context->env;
      const char * name = HB_ISCHAR( 2 ) ? hb_parc( 2 ) : "jcb_sz_v";
      jclass type = ( *env )->GetObjectClass( env, context->bridge );
      jmethodID callback = type ? ( *env )->GetStaticMethodID( env, type, name, "(Ljava/lang/String;)V" ) : NULL;
      if( callback )
      {
         jstring argument = to_java( env, hb_parc( 1 ) );
         if( argument )
            ( *env )->CallStaticVoidMethod( env, type, callback, argument );
         ( *env )->DeleteLocalRef( env, argument );
      }
      ( *env )->DeleteLocalRef( env, type );
   }
}

HB_FUNC( HD_CALLJAVA_S_S )
{
   BridgeContext * context = current_context();
   char * result = NULL;
   if( context && ! ( *context->env )->ExceptionCheck( context->env ) )
   {
      JNIEnv * env = context->env;
      const char * name = HB_ISCHAR( 2 ) ? hb_parc( 2 ) : "jcb_sz_sz";
      jclass type = ( *env )->GetObjectClass( env, context->bridge );
      jmethodID callback = type ? ( *env )->GetStaticMethodID( env, type, name,
         "(Ljava/lang/String;)Ljava/lang/String;" ) : NULL;
      if( callback )
      {
         jstring argument = to_java( env, hb_parc( 1 ) );
         jstring returned = argument ? ( jstring ) ( *env )->CallStaticObjectMethod( env, type, callback, argument ) : NULL;
         if( returned )
            result = from_java( env, returned );
         ( *env )->DeleteLocalRef( env, returned );
         ( *env )->DeleteLocalRef( env, argument );
      }
      ( *env )->DeleteLocalRef( env, type );
   }
   if( result )
      hb_retc_buffer( result );
   else
      hb_retc_null();
}

JNIEXPORT void JNICALL Java_su_harbour_hDroidGUI_Harbour_vmInit( JNIEnv * env, jobject bridge )
{
   HB_SYMBOL_UNUSED( env );
   HB_SYMBOL_UNUSED( bridge );
   hb_vmInit( HB_FALSE );
   hb_cdpSelectID( "UTF8" );
}

JNIEXPORT void JNICALL Java_su_harbour_hDroidGUI_Harbour_vmQuit( JNIEnv * env, jobject bridge )
{
   HB_SYMBOL_UNUSED( env );
   HB_SYMBOL_UNUSED( bridge );
   hb_vmQuit();
   if( home_path )
      hb_xfree( home_path );
   if( hrb_name )
      hb_xfree( hrb_name );
   home_path = hrb_name = NULL;
}

static jstring call_harbour( JNIEnv * env, jobject bridge, const char * name, const char * argument )
{
   BridgeContext scope = { env, bridge };
   BridgeContext * previous = current_context();
   PHB_DYNS symbol = hb_dynsymFindName( name );
   jstring result;
   context_key = &scope;
   if( symbol && hb_dynsymIsFunction( symbol ) )
   {
      hb_vmPushSymbol( hb_dynsymSymbol( symbol ) );
      hb_vmPushNil();
      hb_vmPushString( argument, strlen( argument ) );
      hb_vmDo( 1 );
      result = ( *env )->ExceptionCheck( env ) ? NULL : to_java( env, hb_parc( -1 ) );
   }
   else
      result = to_java( env, "" );
   context_key = previous;
   return result;
}

JNIEXPORT void JNICALL Java_su_harbour_hDroidGUI_Harbour_setHomePath( JNIEnv * env, jobject bridge, jstring path )
{
   HB_SYMBOL_UNUSED( bridge );
   if( home_path )
      hb_xfree( home_path );
   home_path = from_java( env, path );
}

JNIEXPORT void JNICALL Java_su_harbour_hDroidGUI_Harbour_setHrb( JNIEnv * env, jobject bridge, jstring path )
{
   HB_SYMBOL_UNUSED( bridge );
   if( hrb_name )
      hb_xfree( hrb_name );
   hrb_name = from_java( env, path );
}

JNIEXPORT jstring JNICALL Java_su_harbour_hDroidGUI_Harbour_hrbOpen( JNIEnv * env, jobject bridge, jstring name )
{
   char * parameter = name ? from_java( env, name ) : NULL;
   jstring result = call_harbour( env, bridge, "HD_HRBLOAD", parameter ? parameter : ( hrb_name ? hrb_name : "" ) );
   if( parameter )
      hb_xfree( parameter );
   return result;
}

JNIEXPORT jstring JNICALL Java_su_harbour_hDroidGUI_Harbour_hrbCall( JNIEnv * env, jobject bridge, jstring name, jstring argument )
{
   char * function = from_java( env, name );
   char * parameter = from_java( env, argument );
   jstring result = call_harbour( env, bridge, function, parameter );
   hb_xfree( function );
   hb_xfree( parameter );
   return result;
}
