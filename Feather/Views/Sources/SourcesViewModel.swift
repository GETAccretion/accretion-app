//
//  SourcesViewModel.swift
//  Feather
//
//  Created by samara on 30.04.2025.
//

import Foundation
import AltSourceKit
import SwiftUI
import NimbleJSON

// MARK: - Class
// Accretion: on the main actor, because views read all of this while it changes
@MainActor
final class SourcesViewModel: ObservableObject {
	static let shared = SourcesViewModel()
	
	typealias RepositoryDataHandler = Result<ASRepository, Error>
	
	private let _dataService = NBFetchService()
	
	@Published var sources: [AltSource: ASRepository] = [:]
	/// Accretion: sources whose last download failed, so their page can say so and offer a retry
	@Published private(set) var failedSources: Set<AltSource> = []
	/// Accretion: sources being downloaded now, so two pages never download the same one twice
	private var _loadingSources: Set<AltSource> = []
	
	/// Accretion: downloads the given sources that aren't loaded yet (all of them when refreshing).
	/// Any page can call it for just the sources it shows; the others are left alone.
	func fetchSources(_ sources: some Collection<AltSource>, refresh: Bool = false, batchSize: Int = 4) async {
		let pending = sources.filter {
			!_loadingSources.contains($0) && (refresh || self.sources[$0] == nil)
		}
		guard !pending.isEmpty else { return }
		
		_loadingSources.formUnion(pending)
		defer { _loadingSources.subtract(pending) }
		
		failedSources.subtract(pending)
		// drop what is downloaded again, and sources deleted since the last time
		self.sources = self.sources.filter { source, _ in
			source.managedObjectContext != nil && !pending.contains(source)
		}
		
		let dataService = _dataService
		
		for startIndex in stride(from: 0, to: pending.count, by: batchSize) {
			let endIndex = min(startIndex + batchSize, pending.count)
			let batch = pending[startIndex..<endIndex].map { (source: $0, url: $0.sourceURL) }
			
			let batchResults = await withTaskGroup(of: (AltSource, ASRepository?).self, returning: [(AltSource, ASRepository?)].self) { group in
				for (source, url) in batch {
					group.addTask {
						guard let url else {
							return (source, nil)
						}
						
						return await withCheckedContinuation { continuation in
							dataService.fetch(from: url) { (result: RepositoryDataHandler) in
								switch result {
								case .success(let repo):
									continuation.resume(returning: (source, repo))
								case .failure(_):
									continuation.resume(returning: (source, nil))
								}
							}
						}
					}
				}
				
				var results: [(AltSource, ASRepository?)] = []
				for await result in group {
					results.append(result)
				}
				return results
			}
			
			for (source, repo) in batchResults {
				if let repo {
					self.sources[source] = repo
				} else {
					failedSources.insert(source)
				}
			}
		}
	}
}
