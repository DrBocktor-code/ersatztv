import sqlite3
import os

# --- Configuration ---
# 1. FIX THIS PATH: Use the correct path format (e.g., 'C:/Users/admin/...')
# The path provided in your error was: 'C:\Users\admin\AppData\Local\ersatztv\ersatztv.sqlite3'
DB_PATH = r'C:\Users\admin\AppData\Local\ersatztv\ersatztv.sqlite3' 
# ---------------------

def find_zero_duration_media(db_path):
    """Connects to the ErsatzTV database and queries for files with Duration = 0."""
    zero_duration_files = []
    
    if not os.path.exists(db_path):
        print(f"Error: Database file not found at {db_path}")
        return zero_duration_files

    try:
        conn = sqlite3.connect(db_path)
        cursor = conn.cursor()
        
        # The definitive query, linking MediaVersion (for Duration) and MediaFile (for Path)
        query = """
            SELECT 
                T2.Path 
            FROM 
                MediaVersion AS T1 
            INNER JOIN 
                MediaFile AS T2 
            ON 
                T1.Id = T2.Id 
            WHERE 
                T1.Duration = '00:00:00';
        """
        
        cursor.execute(query)
        results = cursor.fetchall()
        
        # Extract the file paths from the results (which are tuples)
        for row in results:
            zero_duration_files.append(row[0])
            
        conn.close()
        
    except sqlite3.Error as e:
        print(f"Database error occurred: {e}")
        # If this still fails, it's likely the column name is wrong (e.g., 'DurationSeconds')
        print("Note: If the error persists, the column name 'Duration' may be incorrect.")
        
    return zero_duration_files

# --- Execution ---
if __name__ == "__main__":
    files = find_zero_duration_media(DB_PATH)
    
    if files:
        print(f"\n✅ Found {len(files)} media files with zero duration:")
        # Save to a file for easy use
        output_filename = 'zero_duration_files.txt'
        with open(output_filename, 'w') as f:
            for file_path in files:
                print(file_path)
                f.write(file_path + '\n')
        print(f"\nList exported to **{output_filename}**")
    elif files is not None:
        print("✅ No media files found with zero duration. (The database is clean!)")