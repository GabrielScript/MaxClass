import os
from dotenv import load_dotenv

load_dotenv()

def validate_gcs():
    print("=== Validando Google Cloud Storage ===")
    try:
        from app.services.storage import StorageService
        
        # Test 1: init service
        storage_svc = StorageService()
        print("[SUCCESS] StorageService (GCS) inicializado com sucesso.")
        print(f"[SUCCESS] Conectado ao Bucket: {storage_svc.bucket.name}")

        # Test 2: generate signed URL
        signed_url, gcs_key = storage_svc.generate_upload_presigned_url(
            session_id="test_session_123",
            chunk_index=0
        )
        print(f"[SUCCESS] Signed URL gerada com sucesso para: {gcs_key}")
        print(f"   Exemplo da URL: {signed_url[:80]}...")

    except Exception as e:
        print(f"[ERROR] Erro ao validar GCS: {type(e).__name__}: {e}")


def validate_fcm():
    print("\n=== Validando Firebase Cloud Messaging ===")
    try:
        from app.services.notification import NotificationService
        
        notif_svc = NotificationService()
        notif_svc._ensure_initialized()
        print("[SUCCESS] Firebase Admin SDK inicializado com sucesso.")
    except Exception as e:
        print(f"[ERROR] Erro ao validar FCM: {type(e).__name__}: {e}")

if __name__ == "__main__":
    validate_gcs()
    validate_fcm()
