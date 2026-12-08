using Npgsql;
using System;
using System.Data;

namespace BakeryManagementSystem
{
    // Connection to the PostgreSQL database.
    // Default: the local database created by database_setup\setup_local_db.ps1.
    // To use another server, set the environment variable BAKERY_DB_CONNECTION
    // to a full Npgsql connection string.
    public static class DatabaseHelper
    {
        private static readonly string connectionString =
            Environment.GetEnvironmentVariable("BAKERY_DB_CONNECTION")
            ?? new NpgsqlConnectionStringBuilder
            {
                Host = "localhost",
                Port = 5432,
                Username = "bakery_app",
                Password = "7sqTt-tvoQsjkdiEs37BRFeS", // local test password (see setup_local_db.ps1)
                Database = "bakery_db",
                SslMode = SslMode.Disable
            }.ToString();

        public static NpgsqlConnection GetConnection()
        {
            return new NpgsqlConnection(connectionString);
        }
    }
}
