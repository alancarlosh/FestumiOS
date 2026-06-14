import PhotosUI
import SwiftUI

struct ProviderServiceFormView: View {
    @StateObject private var viewModel: ProviderServiceFormViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPhoto: PhotosPickerItem?
    let onSaved: (ProviderServiceItem) -> Void

    init(mode: ProviderServiceFormViewModel.Mode, onSaved: @escaping (ProviderServiceItem) -> Void) {
        _viewModel = StateObject(wrappedValue: ProviderServiceFormViewModel(mode: mode))
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Categoria") {
                    Picker("Categoria", selection: $viewModel.category) {
                        ForEach(ProviderServiceCategory.allCases) { category in
                            Text(category.label).tag(category)
                        }
                    }
                }

                Section("Informacion") {
                    TextField("Nombre", text: $viewModel.name)
                    TextField("Subtitulo", text: $viewModel.subtitle)
                    TextField("Precio base", text: $viewModel.unitPriceInput)
                        .keyboardType(.decimalPad)
                    TextField("Descripcion", text: $viewModel.description, axis: .vertical)
                        .lineLimit(3...6)
                }

                if case .create = viewModel.mode {
                    Section("Publicacion") {
                        Toggle("Publicar al guardar", isOn: $viewModel.publishOnSave)
                        Text("Si queda apagado, el servicio se guarda como borrador y no aparece al cliente.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Imagenes") {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label(viewModel.selectedImageName ?? "Seleccionar imagen", systemImage: "photo")
                    }
                    .onChange(of: selectedPhoto) { _, newValue in
                        Task { await loadSelectedImage(newValue) }
                    }

                    TextField("Imagen principal (key)", text: $viewModel.mainImageKey)
                    TextField("Keys adicionales", text: $viewModel.imageKeysInput, axis: .vertical)
                        .lineLimit(2...4)
                }

                if let statusMessage = viewModel.statusMessage {
                    Section {
                        Text(statusMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            if let saved = await viewModel.save() {
                                onSaved(saved)
                                dismiss()
                            }
                        }
                    } label: {
                        if viewModel.isSaving {
                            ProgressView()
                        } else {
                            Text("Guardar")
                        }
                    }
                    .disabled(!viewModel.canSave || viewModel.isSaving)
                }
            }
        }
    }

    private func loadSelectedImage(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        do {
            viewModel.selectedImageData = try await item.loadTransferable(type: Data.self)
            viewModel.selectedImageName = "Imagen seleccionada"
        } catch {
            viewModel.statusMessage = "No se pudo leer la imagen seleccionada."
        }
    }
}

struct ProviderProductFormView: View {
    @StateObject private var viewModel: ProviderProductFormViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPhoto: PhotosPickerItem?
    let onSaved: (ProviderProductItem) -> Void

    init(mode: ProviderProductFormViewModel.Mode, onSaved: @escaping (ProviderProductItem) -> Void) {
        _viewModel = StateObject(wrappedValue: ProviderProductFormViewModel(mode: mode))
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Informacion") {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label(viewModel.selectedImageName ?? "Seleccionar imagen", systemImage: "photo")
                    }
                    .onChange(of: selectedPhoto) { _, newValue in
                        Task { await loadSelectedImage(newValue) }
                    }

                    TextField("Nombre", text: $viewModel.name)
                    TextField("Precio", text: $viewModel.priceInput)
                        .keyboardType(.decimalPad)
                    TextField("Unidad", text: $viewModel.pricingUnit)
                    TextField("Descripcion", text: $viewModel.description, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Estado") {
                    Picker("Estado", selection: $viewModel.status) {
                        Text("Borrador").tag("draft")
                        Text("Publicado").tag("published")
                        Text("Inactivo").tag("inactive")
                    }
                    .pickerStyle(.segmented)
                    Text("Solo los productos publicados aparecen disponibles para cliente.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let statusMessage = viewModel.statusMessage {
                    Section {
                        Text(statusMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            if let saved = await viewModel.save() {
                                onSaved(saved)
                                dismiss()
                            }
                        }
                    } label: {
                        if viewModel.isSaving {
                            ProgressView()
                        } else {
                            Text("Guardar")
                        }
                    }
                    .disabled(!viewModel.canSave || viewModel.isSaving)
                }
            }
        }
    }

    private func loadSelectedImage(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        do {
            viewModel.selectedImageData = try await item.loadTransferable(type: Data.self)
            viewModel.selectedImageName = "Imagen seleccionada"
        } catch {
            viewModel.statusMessage = "No se pudo leer la imagen seleccionada."
        }
    }

}
