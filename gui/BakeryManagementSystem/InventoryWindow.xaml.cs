using Npgsql;
using System;
using System.Data;
using System.Windows;
using System.Windows.Controls;
using System.Xml.Linq;

namespace BakeryManagementSystem
{
    public partial class InventoryWindow : Window
    {
        // --- Class-level field (defined here so all methods can use it) ---
        private DataTable dtIngredients;
        public InventoryWindow()
        {
            InitializeComponent();
            LoadData(); // Load data as soon as the window opens
        }

        // Load the data into the grid
        private void LoadData()
        {
            try
            {
                using (var conn = DatabaseHelper.GetConnection())
                {
                    conn.Open();
                    string query = "SELECT * FROM ingredient ORDER BY ingredient_id";

                    NpgsqlDataAdapter da = new NpgsqlDataAdapter(query, conn);

                    // Fill the class-level field
                    dtIngredients = new DataTable();
                    da.Fill(dtIngredients);

                    // Bind to the on-screen grid
                    dgIngredients.ItemsSource = dtIngredients.DefaultView;
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show("שגיאה בטעינת נתונים: " + ex.Message);
            }
        }

        // Add button
        private void btnAdd_Click(object sender, RoutedEventArgs e)
        {
            // Basic input validation
            if (string.IsNullOrWhiteSpace(txtName.Text) || cmbUnit.SelectedItem == null || string.IsNullOrWhiteSpace(txtCost.Text))
            {
                MessageBox.Show("נא למלא את כל השדות");
                return;
            }

            try
            {
                using (var conn = DatabaseHelper.GetConnection())
                {
                    conn.Open();
                    string query = "INSERT INTO ingredient (name, unit, cost_per_unit, allergen_flag) VALUES (@n, @u, @c, @a)";

                    using (var cmd = new NpgsqlCommand(query, conn))
                    {
                        cmd.Parameters.AddWithValue("n", txtName.Text);
                        cmd.Parameters.AddWithValue("u", (cmbUnit.SelectedItem as ComboBoxItem).Content.ToString());
                        cmd.Parameters.AddWithValue("c", decimal.Parse(txtCost.Text)); // Convert to decimal

                        // Allergen defaults to NO if nothing is selected
                        string allergen = "NO";
                        if (cmbAllergen.SelectedItem != null)
                            allergen = (cmbAllergen.SelectedItem as ComboBoxItem).Content.ToString();

                        cmd.Parameters.AddWithValue("a", allergen);

                        cmd.ExecuteNonQuery(); // Execute the insert
                    }
                }

                // Clear the fields and refresh the grid
                txtName.Clear();
                txtCost.Clear();
                LoadData();
                MessageBox.Show("נוסף בהצלחה!");
            }
            catch (Exception ex)
            {
                MessageBox.Show("שגיאה בהוספה: " + ex.Message);
            }
        }

        // Delete button
        private void btnDelete_Click(object sender, RoutedEventArgs e)
        {
            // Check that a row is selected
            if (dgIngredients.SelectedItem == null)
            {
                MessageBox.Show("נא לבחור שורה למחיקה");
                return;
            }

            // Cast the selected row to a readable object
            DataRowView row = (DataRowView)dgIngredients.SelectedItem;
            int id = (int)row["ingredient_id"]; // Get the ID

            if (MessageBox.Show("האם למחוק את פריט מספר " + id + "?", "אישור מחיקה", MessageBoxButton.YesNo) == MessageBoxResult.Yes)
            {
                try
                {
                    using (var conn = DatabaseHelper.GetConnection())
                    {
                        conn.Open();
                        string query = "DELETE FROM ingredient WHERE ingredient_id = @id";
                        using (var cmd = new NpgsqlCommand(query, conn))
                        {
                            cmd.Parameters.AddWithValue("id", id);
                            cmd.ExecuteNonQuery();
                        }
                    }
                    LoadData(); // Refresh after delete
                }
                catch (Exception ex)
                {
                    MessageBox.Show("לא ניתן למחוק פריט זה (אולי הוא משויך למתכון קיים?)\n" + ex.Message);
                }
            }
        }

        private void btnRefresh_Click(object sender, RoutedEventArgs e)
        {
            LoadData();
        }

        private void btnBack_Click(object sender, RoutedEventArgs e)
        {
            this.Close(); // Close the current window
        }

        // Runs when a grid row is selected
        private void dgIngredients_SelectionChanged(object sender, System.Windows.Controls.SelectionChangedEventArgs e)
        {
            if (dgIngredients.SelectedItem == null) return;

            // Cast the selected row to a readable object
            DataRowView row = (DataRowView)dgIngredients.SelectedItem;

            // Fill the input fields from the row
            txtName.Text = row["name"].ToString();
            txtCost.Text = row["cost_per_unit"].ToString();

            // Select the matching value in the units ComboBox
            string unit = row["unit"].ToString();
            foreach (ComboBoxItem item in cmbUnit.Items)
            {
                if (item.Content.ToString() == unit)
                {
                    cmbUnit.SelectedItem = item;
                    break;
                }
            }

            // Select the matching allergen value
            string allergen = row["allergen_flag"].ToString();
            foreach (ComboBoxItem item in cmbAllergen.Items)
            {
                if (item.Content.ToString() == allergen)
                {
                    cmbAllergen.SelectedItem = item;
                    break;
                }
            }
        }

        private void btnUpdate_Click(object sender, RoutedEventArgs e)
        {
            // 1. Check that a row is selected for update
            if (dgIngredients.SelectedItem == null)
            {
                MessageBox.Show("יש לבחור שורה בטבלה כדי לעדכן אותה");
                return;
            }

            // 2. Get the selected row's ID (so we know which row to update)
            DataRowView row = (DataRowView)dgIngredients.SelectedItem;
            int idToUpdate = (int)row["ingredient_id"];

            try
            {
                using (var conn = DatabaseHelper.GetConnection())
                {
                    conn.Open();
                    // SQL update query
                    string query = "UPDATE ingredient SET name=@n, unit=@u, cost_per_unit=@c, allergen_flag=@a WHERE ingredient_id=@id";

                    using (var cmd = new NpgsqlCommand(query, conn))
                    {
                        // Parameters from the (edited) text boxes
                        cmd.Parameters.AddWithValue("n", txtName.Text);
                        cmd.Parameters.AddWithValue("u", (cmbUnit.SelectedItem as ComboBoxItem).Content.ToString());
                        cmd.Parameters.AddWithValue("c", decimal.Parse(txtCost.Text));

                        string allergen = "NO";
                        if (cmbAllergen.SelectedItem != null)
                            allergen = (cmbAllergen.SelectedItem as ComboBoxItem).Content.ToString();
                        cmd.Parameters.AddWithValue("a", allergen);

                        // The original ID (so we don't update the whole table by mistake!)
                        cmd.Parameters.AddWithValue("id", idToUpdate);

                        cmd.ExecuteNonQuery();
                    }
                }

                // Clear and refresh
                MessageBox.Show("המוצר עודכן בהצלחה!");
                LoadData(); // Reload the grid to show the change

                // Clear the fields
                txtName.Clear();
                txtCost.Clear();
                cmbUnit.SelectedIndex = -1;
                cmbAllergen.SelectedIndex = -1;
            }
            catch (Exception ex)
            {
                MessageBox.Show("שגיאה בעדכון: " + ex.Message);
            }
        }

        // Fires on every keystroke in the search box
        private void txtSearch_TextChanged(object sender, TextChangedEventArgs e)
        {
            if (dtIngredients == null) return;

            // Get the typed text
            string searchText = txtSearch.Text;

            // Filter the view (DataView)
            // Show only rows whose 'name' column contains the typed text
            dtIngredients.DefaultView.RowFilter = $"name LIKE '%{searchText}%'";
        }
    }
}