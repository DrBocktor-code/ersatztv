import sqlite3
import os
import requests

# --- Configuration (MUST BE CORRECTED) ---
# 1. Database Path (Use the r'' prefix or forward slashes)
DB_PATH = r'C:\Users\admin\AppData\Local\ersatztv\ersatztv.sqlite3' 
# 2. ErsatzTV API URL
ERSATZTV_BASE_URL = 'http://localhost:8409' 
# ----------------------------------------

def get_zero_duration_media(db_path):
    """Queries the database for ID and Path of media items with zero duration."""
    # Stores a list of tuples: [(id, path), (id, path), ...]
    zero_duration_media = []
    
    if not os.path.exists(db_path):
        print(f"Error: Database file not found at {db_path}")
        return zero_duration_media

    try:
        conn = sqlite3.connect(db_path)
        cursor = conn.cursor()
        
        # Selecting both the ID (for API delete) and the Path (for disk delete)
        query = """
            SELECT 
                T2.Id, 
                T2.Path
            FROM 
                MediaVersion AS T1 
            INNER JOIN 
                MediaFile AS T2 
            ON 
                T1.Id = T2.Id 
            WHERE 
                T1.Duration = "00:00:00";
        """
        
        cursor.execute(query)
        # Store (id, path) tuples
        zero_duration_media = cursor.fetchall() 
        
        conn.close()
        
    except sqlite3.Error as e:
        print(f"Database error occurred: {e}")
        
    return zero_duration_media

def delete_physical_file(file_path):
    """Deletes the file from the disk."""
    try:
        os.remove(file_path)
        print(f"   [DISK DELETED] {file_path}")
        return True
    except FileNotFoundError:
        print(f"   [FAILED] File not found on disk at: {file_path}")
    except OSError as e:
        print(f"   [FAILED] Error deleting file {file_path}: {e}")
    return False

def delete_ersatztv_record(item_id):
    """Deletes the media item record from the ErsatzTV library via API."""
    url = f"{ERSATZTV_BASE_URL}/api/mediaitem/{item_id}"
    
    try:
        response = requests.delete(url)
        response.raise_for_status()
        print(f"   [DB DELETED] Record ID {item_id}")
        return True
    except requests.exceptions.RequestException as e:
        print(f"   [DB FAILED] Could not delete ID {item_id} from DB. Error: {e}")
    return False

# --- Execution ---
if __name__ == "__main__":
    
    media_to_delete = get_zero_duration_media(DB_PATH)
    
    if not media_to_delete:
        print("✅ No zero-duration media items found to delete.")
        exit()

    print(f"\nFound {len(media_to_delete)} faulty media items.")
    print("--------------------------------------------------")
    
    # List the files for final confirmation
    print("Files targeted for deletion:")
    for _, path in media_to_delete:
        print(f"- {path}")
    
    # 3. Confirmation
    confirmation = input("\n⚠️ WARNING: This will PERMANENTLY delete these files from your disk and library. Continue? (type 'DELETE'): ").strip()
    
    if confirmation == 'DELETE':
        print("\n--- Deleting Items ---")
        deleted_count = 0
        
        for item_id, file_path in media_to_delete:
            print(f"\nProcessing ID {item_id}...")
            
            # Step 1: Delete the physical file
            disk_success = delete_physical_file(file_path)
            
            # Step 2: Delete the library record (only if disk delete succeeds or file was already gone)
            if disk_success or not os.path.exists(file_path):
                 if delete_ersatztv_record(item_id):
                    deleted_count += 1
            else:
                 print(f"   [SKIPPED DB] Did not delete DB record for ID {item_id} as disk deletion failed.")

        
        print(f"\n--- Deletion Complete ---")
        print(f"Total fully cleaned up (disk + library): {deleted_count} out of {len(media_to_delete)} found.")
        print("\nACTION REQUIRED: Run a Library Scan in ErsatzTV to ensure the cache is fully updated.")
        
    else:
        print("Deletion cancelled. No files were deleted.")