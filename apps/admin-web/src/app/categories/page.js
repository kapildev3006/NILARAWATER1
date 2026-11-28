"use client";

import { useState, useEffect } from "react";
import { Plus } from "lucide-react";
import CategoriesKPI from "@/components/categories/CategoriesKPI";
import CategoriesTable from "@/components/categories/CategoriesTable";
import CategoriesListModal from "@/components/categories/CategoriesListModal";
import CategoryDetailModal from "@/components/categories/CategoryDetailModal";
import CategoryFormModal from "@/components/categories/CategoryFormModal";

export default function CategoriesPage() {
  const [modalFilter, setModalFilter] = useState(null);
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [isDetailModalOpen, setIsDetailModalOpen] = useState(false);
  const [selectedCategory, setSelectedCategory] = useState(null);
  const [initialView, setInitialView] = useState("overview");
  const [initialSub, setInitialSub] = useState(null);
  
  const [isFormModalOpen, setIsFormModalOpen] = useState(false);
  const [categoryToEdit, setCategoryToEdit] = useState(null);

  const [categories, setCategories] = useState([]);
  const [products, setProducts] = useState([]);
  const [isLoading, setIsLoading] = useState(true);

  const mapBackendProduct = (p) => {
    const v = p.variants?.[0] || {};
    const catObj = typeof p.category === 'object' ? p.category : null;
    const catName = catObj?.name || (typeof p.category === 'string' ? p.category : 'Uncategorized');
    const stockQty = (p.variants || []).reduce((sum, vr) => sum + (vr.stockQuantity || 0), 0);
    const invValue = (p.variants || []).reduce(
      (sum, vr) => sum + (((vr.discountPricePaise || vr.pricePaise || 0) / 100) * (vr.stockQuantity || 0)),
      0
    );
    return {
      id: p._id,
      name: p.name,
      variant: `${v.weightOrVolume || ''} ${v.unit || ''}`.trim(),
      sku: v.sku || '',
      categoryId: catObj?._id || (typeof p.category === 'string' ? p.category : null),
      category: catName || 'Uncategorized',
      price: (v.discountPricePaise || v.pricePaise || 0) / 100,
      mrp: (v.pricePaise || 0) / 100,
      stock: stockQty,
      inventoryValue: invValue,
      stockStatus: stockQty > 0 ? "In Stock" : "Out of Stock",
      status: p.isActive ? "Active" : "Inactive",
      updatedDate: new Date(p.updatedAt || Date.now()).toLocaleDateString(),
      updatedTime: new Date(p.updatedAt || Date.now()).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }),
      image: p.images && p.images.length > 0 ? p.images[0] : null,
      images: p.images || [],
      description: p.description || ""
    };
  };

  const mapBackendCategory = (c, mappedProducts = []) => {
    const catProducts = mappedProducts.filter(
      (p) => p.categoryId === c._id || p.category?.toLowerCase() === c.name?.toLowerCase()
    );
    const totalInventory = catProducts.reduce((sum, p) => sum + (p.inventoryValue || 0), 0);
    const createdOrUpdated = new Date(c.createdAt || c.updatedAt || Date.now());
    return {
      id: c._id,
      name: c.name,
      description: c.bannerTitle || "No description",
      status: c.isActive ? "Active" : "Inactive",
      statusColor: c.isActive ? "green" : "slate",
      products: catProducts.length,
      categoryProducts: catProducts,
      inventory: Math.round(totalInventory),
      value: Math.round(totalInventory).toLocaleString('en-IN'),
      subcategories: c.subcategories || [],
      iconName: c.iconName || "",
      addedDate: createdOrUpdated.toLocaleDateString(),
      addedTime: createdOrUpdated.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }),
      updatedDate: new Date(c.updatedAt || Date.now()).toLocaleDateString(),
      image: c.imageUrl
    };
  };

  const fetchCategories = async (silent = false) => {
    try {
      if (!silent && categories.length === 0) {
        setIsLoading(true);
      }
      const { fetchWithAuth } = await import('@/lib/api');
      const [catRes, prodRes] = await Promise.all([
        fetchWithAuth('/categories?all=true'),
        fetchWithAuth('/products?all=true&limit=100'),
      ]);
      const mappedProducts = (prodRes.data || []).map(mapBackendProduct);
      setProducts(mappedProducts);
      const mappedCategories = (catRes.data || []).map((c) => mapBackendCategory(c, mappedProducts));
      setCategories(mappedCategories);
    } catch (err) {
      console.error("Failed to fetch categories:", err);
    } finally {
      setIsLoading(false);
    }
  };

  const handleCategorySuccess = (savedCategory, isEditing) => {
    setIsFormModalOpen(false);
    if (!savedCategory) {
      fetchCategories(true);
      return;
    }
    const mapped = mapBackendCategory(savedCategory, products);
    if (isEditing) {
      setCategories(prev => prev.map(c => c.id === mapped.id ? { ...c, ...mapped } : c));
    } else {
      setCategories(prev => [...prev, mapped]);
    }
  };

  useEffect(() => {
    fetchCategories();
  }, []);

  const handleRowClick = (category, viewMode = "overview") => {
    setSelectedCategory(category);
    setInitialView(viewMode);
    setInitialSub(null);
    setIsDetailModalOpen(true);
  };

  const handleSubcategoryClick = (parentCategory, subcategory) => {
    setSelectedCategory(parentCategory);
    setInitialView("products");
    setInitialSub(subcategory);
    setIsDetailModalOpen(true);
  };

  const handleEditClick = (category) => {
    setCategoryToEdit(category);
    setIsFormModalOpen(true);
    setIsDetailModalOpen(false);
  };

  const handleAddClick = () => {
    setCategoryToEdit(null);
    setIsFormModalOpen(true);
  };

  return (
    <div className="max-w-[1600px] mx-auto pb-10">
      {/* Page Header */}
      <div className="flex flex-col md:flex-row md:items-center justify-between mb-8 gap-4">
        <div>
          <h1 className="text-3xl font-black text-slate-800 tracking-tight mb-1">Categories</h1>
          <p className="text-sm font-medium text-slate-500">Organize your products with categories and subcategories</p>
        </div>
        <div className="flex items-center gap-3">
          <button 
            onClick={handleAddClick}
            className="flex items-center px-4 py-2.5 bg-teal-600 text-white rounded-xl text-sm font-bold hover:bg-teal-700 transition-colors shadow-sm"
          >
            <Plus className="w-4 h-4 mr-2" />
            Add New Category
          </button>
        </div>
      </div>

      {/* KPI Cards */}
      <CategoriesKPI
        categories={categories}
        modalFilter={modalFilter}
        setModalFilter={setModalFilter}
        setIsModalOpen={setIsModalOpen}
      />

      {/* Main Table */}
      <CategoriesTable
        categories={categories}
        onRowClick={handleRowClick}
        onEditClick={handleEditClick}
      />

      {/* List Modal triggered by KPI Cards */}
      <CategoriesListModal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        filter={modalFilter}
        categories={categories}
        products={products}
        onRowClick={handleRowClick}
        onSubcategoryClick={handleSubcategoryClick}
      />

      {/* Detail Modal triggered by Table Row Click */}
      <CategoryDetailModal
        isOpen={isDetailModalOpen}
        onClose={() => setIsDetailModalOpen(false)}
        category={selectedCategory}
        onEditClick={handleEditClick}
        initialView={initialView}
        initialSubcategory={initialSub}
      />

      {/* Form Modal for Add/Edit Category */}
      <CategoryFormModal
        isOpen={isFormModalOpen}
        onClose={() => setIsFormModalOpen(false)}
        categoryToEdit={categoryToEdit}
        onSuccess={handleCategorySuccess}
      />

    </div>
  );
}
